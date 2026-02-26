const Transaction = require('../models/transaction.model.js');

// 1. ADD TRANSACTION
exports.addTransaction = async (req, res) => {
    try {
        const { title, amount, category, isIncome, email } = req.body;

        // Verify data is arriving
        console.log("--- New Transaction Attempt ---");
        console.log("Data:", { title, amount, category, isIncome, email });

        if (!email) {
            console.log("Error: No email provided in request body");
            return res.status(400).json({ message: "User email is required" });
        }

        const newTransaction = new Transaction({
            title,
            amount,
            category,
            isIncome,
            email 
        });

        const savedTransaction = await newTransaction.save();
        console.log("Success: Transaction saved to DB");
        res.status(201).json(savedTransaction);
        
    } catch (error) {
        // This log will tell you EXACTLY why MongoDB is saying '500'
        console.error("DATABASE SAVE ERROR:", error.message); 
        res.status(500).json({ message: "Database Error", details: error.message });
    }
};

// 2. GET TRANSACTIONS (Filtered by User)
exports.getTransactions = async (req, res) => {
    try {
        const { email } = req.query;

        if (!email) {
            console.log("Error: Fetch requested without email query param");
            return res.status(400).json({ message: "Email parameter is required" });
        }

        // Only find transactions belonging to this specific email
        const transactions = await Transaction.find({ email: email }).sort({ createdAt: -1 });

        console.log(`Success: Found ${transactions.length} items for ${email}`);
        res.status(200).json(transactions);
    } catch (error) {
        console.error("FETCH ERROR:", error.message);
        res.status(500).json({ message: "Server error", error: error.message });
    }
};