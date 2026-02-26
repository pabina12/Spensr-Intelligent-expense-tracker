const express     = require("express");
const router      = express.Router();
const Transaction = require("../models/transaction.model.js");
const User        = require("../models/user.js");
const { protect } = require('../middleware/auth.middleware.js');
const payment     = require('../controllers/payment.controller.js');

// ── Activate Premium (protected — token required) ─────────────────────────────
// ✅ ONE route only — the old unprotected duplicate has been removed
router.post('/transactions/activate-premium', protect, payment.activatePremium);

// ── Get transactions for a user ───────────────────────────────────────────────
router.get("/transactions", async (req, res) => {
  try {
    const { email } = req.query;
    if (!email) {
      return res.status(400).json({ message: "Email is required to fetch data" });
    }
    const transactions = await Transaction.find({ email }).sort({ createdAt: -1 });
    res.json(transactions);
  } catch (error) {
    res.status(500).json({ message: "Server error" });
  }
});

// ── Create new transaction ────────────────────────────────────────────────────
router.post("/transactions", async (req, res) => {
  const { title, amount, category, isIncome, email } = req.body;
  try {
    const newTransaction = new Transaction({ title, amount, category, isIncome, email });
    await newTransaction.save();
    res.status(201).json(newTransaction);
  } catch (error) {
    console.error("Save Error:", error.message);
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;