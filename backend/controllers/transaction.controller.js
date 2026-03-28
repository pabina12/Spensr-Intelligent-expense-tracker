const User = require('../models/user');
const Transaction = require('../models/transaction.model.js');
const { sendNotification } = require("../utils/notification.js");
const admin = require('firebase-admin');
const db    = admin.firestore();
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


exports.addTransaction = async (req, res) => {
  console.log('🔍 addTransaction called - version: MONGODB');
  try {
    const { title, amount, category, emoji, isIncome, email } = req.body;
    const normalizedEmail = email?.trim().toLowerCase(); // ✅ declare it here

    console.log('📧 Looking up FCM token for:', normalizedEmail);

    if (!normalizedEmail) {
      return res.status(400).json({ message: "User email is required" });
    }

    const newTransaction = new Transaction({
      title, amount, category, emoji, isIncome,
      email: normalizedEmail, // ✅ store normalized
    });

    const savedTransaction = await newTransaction.save();

    const { uid, fcmToken } = await getUserByEmail(normalizedEmail); // ✅ now defined
    console.log('🔑 fcmToken found:', fcmToken ? 'YES ✅' : 'NO ❌');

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