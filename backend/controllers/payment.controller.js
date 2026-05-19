const axios            = require('axios');
const User             = require('../models/user');
const { sendNotification } = require('../utils/notification');
const { buildPlanInfo }    = require('./auth.controller.js');

const PLAN_CONFIG = {
  free:      { label: 'Free',        days: 0,    price: 0,    free: true  },
  trial:     { label: '7-Day Trial', days: 7,    price: 0,    free: true  },
  monthly:   { label: 'Elite',       days: 30,   price: 299,  free: false },
  quarterly: { label: 'Royal',       days: 90,   price: 799,  free: false },
  lifetime:  { label: 'Unlimited',   days: null, price: 1499, free: false },
};

const PLAN_ALIASES = {
  elite:     'monthly',
  royal:     'quarterly',
  unlimited: 'lifetime',
};

const notifyUser = async (user, title, body) => {
  if (!user) return;
  try {
    await sendNotification({
      token:  user.fcmToken  ?? null,
      userId: user.firebaseUid ?? null,
      type:   'payment',
      title,
      body,
      metadata: {},
    });
  } catch (e) {
    console.warn('[FCM] Non-critical failure:', e.message);
  }
};

// ─── POST /api/payment/activate-trial ────────────────────────────────────────
exports.activateTrial = async (req, res, next) => {
  try {
    const user = req.user;

    // Block if user already used trial at any point in the past
    const alreadyUsedTrial = user.paymentHistory?.some(p => p.plan === 'trial');
    if (alreadyUsedTrial) {
      return res.status(400).json({
        message: 'You have already used your free trial. Please choose a paid plan.',
      });
    }

    // Block if user already has an active paid plan (trial users CAN buy paid plans)
    const hasPaidActivePlan =
      user.isPremium &&
      user.plan !== 'free' &&
      user.plan !== 'trial' &&
      (user.planExpiryDate === null || new Date() < new Date(user.planExpiryDate));

    if (hasPaidActivePlan) {
      return res.status(400).json({
        message: `You already have an active ${user.plan} plan. Trial is not available.`,
      });
    }

    const now        = new Date();
    const expiryDate = new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000);

    // Use findById + save so the pre-save hook runs and sets features correctly
    const userRecord = await User.findById(user._id);
    userRecord.plan          = 'trial';
    userRecord.planStartDate  = now;
    userRecord.planExpiryDate = expiryDate;
    userRecord.isPremium      = true;
    userRecord.paymentHistory.push({
      transactionId: `TRIAL-${Date.now()}-${user._id}`,
      plan:   'trial',
      amount: 0,
      status: 'success',
      date:   now,
    });

    const updated = await userRecord.save();

    console.log(`[TRIAL] Activated for ${user.email} — expires ${expiryDate.toDateString()}`);
    await notifyUser(updated, '🎉 Trial Started!', 'Your 7-day free trial is now active. Enjoy Spensr Premium!');

    return res.status(200).json({
      status:  'success',
      message: '7-day trial activated!',
      data:    buildPlanInfo(updated),
    });
  } catch (e) {
    next(e);
  }
};

// ─── POST /api/payment/initiate ───────────────────────────────────────────────
exports.initiate = async (req, res, next) => {
  try {
    let planKey = String(req.body.plan || '').toLowerCase();
    if (PLAN_ALIASES[planKey]) planKey = PLAN_ALIASES[planKey];
    const config = PLAN_CONFIG[planKey];

    if (!config)
      return res.status(400).json({ message: `Invalid plan. Choose: ${Object.keys(PLAN_CONFIG).join(', ')}` });
    if (config.free)
      return res.status(400).json({ message: 'Trial is free — use /activate-trial instead.' });

    const user = req.user;

    // Block only if user has an active NON-trial paid plan
    const hasActivePaidPlan =
      user.isPremium &&
      user.plan !== 'free' &&
      user.plan !== 'trial' &&
      (user.planExpiryDate === null || new Date() < new Date(user.planExpiryDate));

    if (hasActivePaidPlan) {
      return res.status(400).json({
        message: `You already have an active ${user.plan} plan. You can upgrade once it expires.`,
      });
    }

    const txnId = `TXN-${Date.now()}-${user._id}`;

    await User.findByIdAndUpdate(user._id, {
      $push: {
        paymentHistory: {
          transactionId: txnId,
          plan:   planKey,
          amount: config.price,
          status: 'pending',
          date:   new Date(),
        },
      },
    });

    return res.status(200).json({
      status: 'success',
      data:   { txnId, productName: config.label, amount: config.price.toString(), plan: planKey },
    });
  } catch (e) {
    next(e);
  }
};

// ─── POST /api/payment/verify-and-activate ────────────────────────────────────
exports.verifyAndActivate = async (req, res, next) => {
  try {
    const { refId, txnId, totalAmount, plan } = req.body;
    let planKey = String(plan || '').toLowerCase();
    if (PLAN_ALIASES[planKey]) planKey = PLAN_ALIASES[planKey];
    const config = PLAN_CONFIG[planKey];

    if (!config)
      return res.status(400).json({ message: 'Invalid plan' });

    let verified = false;
    try {
      const r = await axios.get('https://rc.esewa.com.np/mobile/transaction', {
        params: { txnRefId: refId, amount: totalAmount, productId: txnId, scd: 'EPAYTEST' },
      });
      verified = r.data?.TransactionDetails?.Status === 'COMPLETE';
    } catch (e) {
      if (process.env.NODE_ENV !== 'production') verified = true;
    }

    if (!verified)
      return res.status(400).json({ message: 'Payment verification failed' });

    const now    = new Date();
    const expiry = config.days ? new Date(Date.now() + config.days * 24 * 60 * 60 * 1000) : null;

    // Use findById + save so the pre-save hook runs and sets features correctly
    const userRecord = await User.findById(req.user._id);
    if (!userRecord)
      return res.status(404).json({ message: 'User not found' });

    userRecord.plan          = planKey;
    userRecord.isPremium      = true;
    userRecord.planStartDate  = now;
    userRecord.planExpiryDate = expiry;
    userRecord.paymentHistory.push({
      transactionId: txnId,
      esewaRefId:    refId,
      plan:          planKey,
      amount:        totalAmount || config.price,
      status:        'success',
      date:          now,
    });

    const updatedUser = await userRecord.save();

    console.log(`[ACTIVATE] ${planKey} for ${req.user.email}`);
    await notifyUser(updatedUser, '💎 Plan Activated!', `Welcome to ${config.label}!`);

    return res.status(200).json({
      status:  'success',
      message: `${config.label} activated!`,
      data:    buildPlanInfo(updatedUser),
    });
  } catch (e) {
    next(e);
  }
};

// ─── GET /api/payment/plan ────────────────────────────────────────────────────
exports.getPlan = async (req, res, next) => {
  try {
    return res.status(200).json({ status: 'success', data: buildPlanInfo(req.user) });
  } catch (e) {
    next(e);
  }
};

// ─── LEGACY: POST /api/transactions/activate-premium ─────────────────────────
// Kept for backward compatibility but now uses findById + save
// so the pre-save hook always runs and features are set correctly.
exports.activatePremium = async (req, res, next) => {
  try {
    let planKey = String(req.body.plan || '').toLowerCase();
    if (PLAN_ALIASES[planKey]) planKey = PLAN_ALIASES[planKey];
    const config = PLAN_CONFIG[planKey];

    if (!config) return res.status(400).json({ message: 'Invalid plan' });

    const userId = req.user?._id;
    if (!userId) return res.status(401).json({ message: 'Not authorized' });

    const now        = new Date();
    const expiryDate = config.days ? new Date(now.getTime() + config.days * 24 * 60 * 60 * 1000) : null;

    // findById + save ensures pre-save hook fires and features are set correctly
    const user = await User.findById(userId);
    if (!user) return res.status(404).json({ message: 'User not found' });

    // Block if user already has an active NON-trial paid plan
    const hasActivePaidPlan =
      user.isPremium &&
      user.plan !== 'free' &&
      user.plan !== 'trial' &&
      (user.planExpiryDate === null || new Date() < new Date(user.planExpiryDate));

    if (hasActivePaidPlan) {
      return res.status(400).json({
        message: `You already have an active ${user.plan} plan. You can upgrade once it expires.`,
      });
    }

    user.isPremium      = true;
    user.plan           = planKey;
    user.planStartDate  = now;
    user.planExpiryDate = expiryDate;
    user.paymentHistory.push({
      transactionId: `MANUAL-${Date.now()}-${userId}`,
      plan:   planKey,
      amount: config.price,
      status: 'success',
      date:   now,
    });

    await user.save();

    console.log(`[ACTIVATE_PREMIUM] ${planKey} for ${user.email} — expiry: ${expiryDate}`);
    await notifyUser(user, '💎 Premium Active!', `Welcome to ${config.label}!`);

    return res.status(200).json({ success: true, plan: user.plan, expiry: user.planExpiryDate });
  } catch (e) {
    next(e);
  }
};