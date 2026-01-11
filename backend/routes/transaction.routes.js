const express = require('express');
const router = express.Router();
const transactionController = require('../controllers/transaction.controller');

// Route for adding a transaction
router.post('/transactions', transactionController.addTransaction);

// Route for fetching all transactions
router.get('/transactions', transactionController.getTransactions);

module.exports = router;
