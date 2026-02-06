const express = require("express");
const router = express.Router();
const Transaction = require("../models/transaction.model");

// GET all transactions
router.get("/transactions", async (req, res) => {
  try {
    const transactions = await Transaction.find().sort({ createdAt: -1 });
    res.json(transactions);
  } catch (error) {
    res.status(500).json({ message: "Server error" });
  }
});

// POST new transaction
router.post("/transactions", async (req, res) => {
  const { title, amount, category, isIncome } = req.body;
  try {
    const newTransaction = new Transaction({ title, amount, category, isIncome });
    await newTransaction.save();
    res.status(201).json({ message: "Transaction added successfully!" });
  } catch (error) {
    res.status(500).json({ message: "Server error" });
  }
});

// POST Activate Premium
// Ensure Flutter calls: http://10.0.2.2:5000/api/transactions/activate-premium
router.post("/transactions/activate-premium", async (req, res) => {
  const { email, plan } = req.body;
  try {
    console.log(`✅ Received Premium Request for: ${email} (Plan: ${plan})`);
    
    // Logic to update user database would go here
    
    res.status(200).json({ 
      success: true, 
      message: "Premium activated successfully!" 
    });
  } catch (error) {
    console.error("Activation Error:", error);
    res.status(500).json({ message: "Internal Server Error" });
  }
});

module.exports = router;