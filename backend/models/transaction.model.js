const mongoose = require('mongoose');

// Transaction Schema
const transactionSchema = new mongoose.Schema({
  title: { type: String, required: true },
  amount: { type: Number, required: true },
  category: { type: String, required: true },
  isIncome: { type: Boolean, required: true },
  createdAt: { type: Date, default: Date.now },
});

// Create Transaction model
const Transaction = mongoose.model('Transaction', transactionSchema);

module.exports = Transaction;
