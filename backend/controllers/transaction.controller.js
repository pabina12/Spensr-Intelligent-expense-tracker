const Transaction = require('../models/transaction.model');
// Controller to handle adding a new transaction
exports.addTransaction = async (req, res) => {
  try {
    const { title, amount, category, isIncome, userId } = req.body; // Receive userId

    const newTransaction = new Transaction({
      userId, // Save it here
      title,
      amount,
      category,
      isIncome,
    });

    await newTransaction.save();
    res.status(201).json({ message: 'Success', data: newTransaction });
  } catch (error) {
    res.status(500).json({ message: 'Error adding transaction' });
  }
};

// Controller to handle fetching specific user transactions
exports.getTransactions = async (req, res) => {
  try {
    const { userId } = req.query; // Get userId from query params
    const transactions = await Transaction.find({ userId }).sort({ createdAt: -1 });
    res.status(200).json(transactions);
  } catch (error) {
    res.status(500).json({ message: 'Error fetching transactions' });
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
