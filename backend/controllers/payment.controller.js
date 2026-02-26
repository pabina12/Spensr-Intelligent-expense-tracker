const axios            = require('axios');
const User             = require('../models/user');
const { sendNotification } = require('../utils/notification');
const { buildPlanInfo }    = require('./auth.controller.js'); // ✅ single source of truth

// ─── Plan Configuration ───────────────────────────────────────────────────────
const PLAN_CONFIG = {
  trial:     { label: '7-Day Trial', days: 7,    price: 0,    free: true  },
  elite:     { label: 'Elite',       days: 30,   price: 299,  free: false },
  royal:     { label: 'Royal',       days: 90,   price: 799,  free: false },
  unlimited: { label: 'Unlimited',   days: null, price: 1499, free: false },
};

// ─── Helper ───────────────────────────────────────────────────────────────────
const notifyUser = async (user, title, body) => {
  if (!user?.fcmToken) return;
  try {
    await sendNotification({ token: user.fcmToken, title, body });
  } catch (e) {
    console.warn('[FCM] Non-critical failure:', e.message);
  }
};

// ─── POST /api/payment/activate-trial ────────────────────────────────────────
exports.activateTrial = async (req, res, next) => {
  try {
    const user = req.user;

    if (user.plan !== 'none') {
      return res.status(400).json({
        message: user.plan === 'trial'
          ? 'You already have an active trial.'
          : 'Trial is only available for accounts with no current plan.',
      });
    }

    const now        = new Date();
    const expiryDate = new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000);

    const updated = await User.findByIdAndUpdate(
      user._id,
      {
        $set: {
          plan:          'trial',
          planStartDate:  now,
          planExpiryDate: expiryDate,
          isPremium:      true,
        },
        $push: {
          paymentHistory: {
            transactionId: `TRIAL-${Date.now()}-${user._id}`,
            plan:   'trial',
            amount: 0,
            status: 'success',
            date:   now,
          },
        },
      },
      { new: true }
    );

    console.log(`[TRIAL] ✅ Activated for ${user.email} — expires ${expiryDate.toDateString()}`);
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
    const planKey = String(req.body.plan || '').toLowerCase();
    const config  = PLAN_CONFIG[planKey];

    if (!config)
      return res.status(400).json({ message: `Invalid plan. Choose: ${Object.keys(PLAN_CONFIG).join(', ')}` });
    if (config.free)
      return res.status(400).json({ message: 'Trial is free — use /activate-trial instead.' });

    const user = req.user;
    if (user.plan === planKey && user.isPremium)
      return res.status(400).json({ message: `You already have an active ${config.label} plan.` });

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
    const planKey = String(plan || '').toLowerCase();
    const config  = PLAN_CONFIG[planKey];

    if (!config)
      return res.status(400).json({ message: 'Invalid plan' });

    // 1. eSewa verification (sandbox fallback for non-production)
    let verified = false;
    try {
      const r = await axios.get('https://rc.esewa.com.np/mobile/transaction', {
        params: { txnRefId: refId, amount: totalAmount, productId: txnId, scd: 'EPAYTEST' },
      });
      verified = r.data?.TransactionDetails?.Status === 'COMPLETE';
    } catch (e) {
      if (process.env.NODE_ENV !== 'production') verified = true; // sandbox bypass
    }

    if (!verified)
      return res.status(400).json({ message: 'Payment verification failed' });

    // 2. Activate plan
    const expiry = config.days
      ? new Date(Date.now() + config.days * 24 * 60 * 60 * 1000)
      : null;

    const updatedUser = await User.findByIdAndUpdate(
      req.user._id,
      {
        $set: { plan: planKey, isPremium: true, planExpiryDate: expiry },
        $push: { paymentHistory: { transactionId: txnId, status: 'success', date: new Date() } },
      },
      { new: true }
    );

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
exports.activatePremium = async (req, res, next) => {
  try {
    const planKey = String(req.body.plan || '').toLowerCase();
    const config  = PLAN_CONFIG[planKey];

    if (!config) return res.status(400).json({ message: 'Invalid plan' });

    const userId = req.user?._id;
    if (!userId) return res.status(401).json({ message: 'Not authorized' });

    const now        = new Date();
    const expiryDate = config.days
      ? new Date(now.getTime() + config.days * 24 * 60 * 60 * 1000)
      : null;

    const user = await User.findByIdAndUpdate(
      userId,
      { isPremium: true, plan: planKey, planStartDate: now, planExpiryDate: expiryDate },
      { new: true }
    );
    if (!user) return res.status(404).json({ message: 'User not found' });

    await notifyUser(user, '💎 Premium Active!', `Welcome to ${config.label}!`);
    return res.status(200).json({ success: true, plan: user.plan, expiry: user.planExpiryDate });
  } catch (e) {
    next(e);
  }
};