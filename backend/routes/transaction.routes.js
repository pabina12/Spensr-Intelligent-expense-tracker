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
  const { title, amount, category, emoji, isIncome, email } = req.body;
  try {
    const newTransaction = new Transaction({ title, amount, category, emoji, isIncome, email });
    await newTransaction.save();
    res.status(201).json(newTransaction);
  } catch (error) {
    console.error("Save Error:", error.message);
    res.status(500).json({ error: error.message });
  }
});
// ── Delete a transaction ──────────────────────────────────────────────────────
router.delete("/transactions/:id", async (req, res) => {
  try {
    const { id } = req.params;
    const { email } = req.query; // Verification check from your Flutter query parameters

    if (!id || !email) {
      return res.status(400).json({ message: "Transaction ID and Email are required" });
    }

    // findOneAndDelete ensures the transaction belongs to the requesting user
    const deletedTransaction = await Transaction.findOneAndDelete({ 
      _id: id, 
      email: email 
    });

    if (!deletedTransaction) {
      return res.status(404).json({ message: "Transaction not found or unauthorized" });
    }

    res.status(200).json({ success: true, message: "Transaction deleted successfully" });
  } catch (error) {
    console.error("Delete Error:", error.message);
    res.status(500).json({ message: "Server error during deletion" });
  }
});

// ── Update a transaction ──────────────────────────────────────────────────────
router.put("/transactions/:id", async (req, res) => {
  try {
    const { id } = req.params;
    const { email } = req.query;
    const updateData = req.body;

    const updatedTransaction = await Transaction.findOneAndUpdate(
      { _id: id, email: email },
      { $set: updateData },
      { new: true } // returns the modified document
    );

    if (!updatedTransaction) {
      return res.status(404).json({ message: "Transaction not found" });
    }

    res.status(200).json(updatedTransaction);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});
module.exports = router;