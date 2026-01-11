const Transaction = require('../models/transaction.model');

// Controller to handle adding a new transaction
exports.addTransaction = async (req, res) => {
  try {
    const { title, amount, category, isIncome } = req.body;

    // Create a new transaction
    const newTransaction = new Transaction({
      title,
      amount,
      category,
      isIncome,
    });

    // Save the transaction to the database
    await newTransaction.save();

    res.status(201).json({
      message: 'Transaction added successfully',
      data: newTransaction,
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Error adding transaction' });
  }
};

// Controller to handle fetching all transactions
exports.getTransactions = async (req, res) => {
  try {
    const transactions = await Transaction.find().sort({ createdAt: -1 });
    res.status(200).json(transactions);
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Error fetching transactions' });
  }
};
