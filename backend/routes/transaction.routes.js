const express = require("express");
const router = express.Router();
const Transaction = require("../models/transaction.model"); // Correct path to the transaction model

// Route to fetch all transactions (no userId filter)
router.get("/transactions", async (req, res) => {
  try {
    const transactions = await Transaction.find().sort({ createdAt: -1 }); // No userId filter
    res.json(transactions);
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Server error" });
  }
});

// Route to save a transaction (no userId required)
router.post("/transactions", async (req, res) => {
  const { title, amount, category, isIncome } = req.body; // Removed userId requirement

  try {
    const newTransaction = new Transaction({
      title,
      amount,
      category,
      isIncome,
    });

    await newTransaction.save();
    res.status(201).json({ message: "Transaction added successfully!" });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Server error" });
  }
});

module.exports = router;
