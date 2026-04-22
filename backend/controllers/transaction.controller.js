const User = require('../models/user');
const Transaction = require('../models/transaction.model.js');
const Budget = require('../models/budget.model.js');
const { sendNotification } = require("../utils/notification.js");
const admin = require('firebase-admin');
const db = admin.firestore();

// ─── Helpers ────────────────────────────────────────────────────────────────

const getCurrentMonthYear = () => {
  const date = new Date();
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  return `${year}-${month}`;
};

const getUserByEmail = async (email) => {
  try {
    const normalizedEmail = email?.trim().toLowerCase();
    const user = await User.findOne({ email: normalizedEmail });
    if (!user) {
      console.warn('[getUserByEmail] No user found for:', normalizedEmail);
      return { uid: null, fcmToken: null };
    }
    console.log('[getUserByEmail] ✅ Found user, fcmToken:', user.fcmToken ? 'present' : 'missing');
    return {
      uid:      user.firebaseUid ?? null,
      fcmToken: user.fcmToken    ?? null,
    };
  } catch (err) {
    console.error('[getUserByEmail] ❌', err.message);
    return { uid: null, fcmToken: null };
  }
};

// ─── Budget Alert ────────────────────────────────────────────────────────────

const checkAndSendBudgetAlert = async (budget, email) => {
  // Skip if alerts disabled or already sent for this period
  if (!budget.alertsEnabled || budget.alertSent) return;

  const spent = budget.spent || 0;
  const threshold = (budget.alertThreshold / 100) * budget.limitAmount;

  if (spent >= threshold) {
    const budgetType = budget.category ? `${budget.category} category` : 'overall';
    const percentageUsed = Math.round((spent / budget.limitAmount) * 100);

    const { fcmToken } = await getUserByEmail(email);
    if (fcmToken) {
      await sendNotification({
        token: fcmToken,
        type: 'budget_alert',
        title: '💰 Budget Alert!',
        body: `You've used ${percentageUsed}% of your ${budgetType} budget (Rs. ${spent.toFixed(2)} of Rs. ${budget.limitAmount})`,
        metadata: {
          budgetId: budget._id.toString(),
          category: budget.category || 'overall',
          spent:    String(spent),
          limit:    String(budget.limitAmount),
        },
      });
    }

    // Mark alert as sent so it doesn't fire again this month
    await Budget.updateOne({ _id: budget._id }, { alertSent: true });
  }
};

// ─── Budget Updater ──────────────────────────────────────────────────────────

const updateBudgetsForTransaction = async (email, category, amount, isIncome) => {
  if (isIncome) return; // Only expenses count against budgets

  const normalizedEmail = email.toLowerCase().trim();
  const budgetMonth = getCurrentMonthYear();

  try {
    // Update overall budget
    const overallBudget = await Budget.findOne({
      email: normalizedEmail,
      monthYear: budgetMonth,
      category: null,
    });

    if (overallBudget) {
      await Budget.updateOne({ _id: overallBudget._id }, { $inc: { spent: amount } });
      await checkAndSendBudgetAlert(
        { ...overallBudget.toObject(), spent: overallBudget.spent + amount },
        normalizedEmail
      );
    }

    // Update category budget
    const categoryBudget = await Budget.findOne({
      email: normalizedEmail,
      monthYear: budgetMonth,
      category,
    });

    if (categoryBudget) {
      await Budget.updateOne({ _id: categoryBudget._id }, { $inc: { spent: amount } });
      await checkAndSendBudgetAlert(
        { ...categoryBudget.toObject(), spent: categoryBudget.spent + amount },
        normalizedEmail
      );
    }
  } catch (error) {
    console.error('Error updating budgets for transaction:', error);
  }
};

// ─── Controllers ─────────────────────────────────────────────────────────────

exports.addTransaction = async (req, res) => {
  console.log('🔍 addTransaction called - version: MONGODB');
  try {
    const { title, amount, category, emoji, isIncome, email } = req.body;
    const normalizedEmail = email?.trim().toLowerCase();

    console.log('📧 Looking up FCM token for:', normalizedEmail);

    if (!normalizedEmail) {
      return res.status(400).json({ message: "User email is required" });
    }

    const newTransaction = new Transaction({
      title, amount, category, emoji, isIncome,
      email: normalizedEmail,
    });

    const savedTransaction = await newTransaction.save();

    const { uid, fcmToken } = await getUserByEmail(normalizedEmail);
    console.log('🔑 fcmToken found:', fcmToken ? 'YES ✅' : 'NO ❌');

    // Send transaction notification
    const prefix = isIncome ? '💰 Income' : '💸 Expense';
    const sign   = isIncome ? '+' : '-';

    await sendNotification({
      userId:   uid,
      token:    fcmToken,
      type:     'transaction',
      title:    `${prefix} Added`,
      body:     `${emoji ?? ''} ${title} — ${sign}Rs. ${amount}`.trim(),
      metadata: {
        transactionId: savedTransaction._id.toString(),
        category,
        amount:   String(amount),
        isIncome: String(isIncome),
      },
    });

    // Check budget thresholds and send alert if needed
    await updateBudgetsForTransaction(normalizedEmail, category, amount, isIncome);

    res.status(201).json(savedTransaction);
  } catch (error) {
    console.error("DATABASE SAVE ERROR:", error.message);
    if (!res.headersSent) {
      res.status(500).json({ message: "Database Error", details: error.message });
    }
  }
};

exports.getTransactions = async (req, res) => {
  try {
    const { email } = req.query;

    if (!email) {
      console.log("Error: Fetch requested without email query param");
      return res.status(400).json({ message: "Email parameter is required" });
    }

    const transactions = await Transaction.find({ email }).sort({ createdAt: -1 });

    console.log(`Success: Found ${transactions.length} items for ${email}`);
    res.status(200).json(transactions);
  } catch (error) {
    console.error("FETCH ERROR:", error.message);
    res.status(500).json({ message: "Server error", error: error.message });
  }
};