import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';

class TransactionService extends ChangeNotifier {
  static const String _baseUrl = 'http://10.0.2.2:5000/api';
  
  // Fixed duplicate property issue
  List<TransactionModel> _transactions = [];
  List<TransactionModel> get transactions => _transactions;
  
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  
  DateTime _lastUpdated = DateTime.now();
  DateTime get lastUpdated => _lastUpdated;
  
  // Add a stream controller for real-time updates
  final StreamController<List<TransactionModel>> _transactionsStreamController = 
      StreamController<List<TransactionModel>>.broadcast();
  Stream<List<TransactionModel>> get transactionsStream => 
      _transactionsStreamController.stream;
  
  // Add error handling
  String? _error;
  String? get error => _error;
  
  TransactionService() {
    // Initialize by fetching transactions
    fetchTransactions();
  }
  
  Future<void> fetchTransactions() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/transactions'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        _transactions = data.map((e) => TransactionModel.fromJson(e)).toList();
        
        // Sort by date descending (newest first)
        _transactions.sort((a, b) {
          final aDate = a.createdAt ?? DateTime(0);
          final bDate = b.createdAt ?? DateTime(0);
          return bDate.compareTo(aDate);
        });
        
        _lastUpdated = DateTime.now();
        _error = null;
        
        // Emit to stream
        _transactionsStreamController.add(_transactions);
      } else {
        _error = 'Failed to load transactions: ${response.statusCode}';
        throw Exception(_error);
      }
    } catch (e) {
      _error = 'Error fetching transactions: $e';
      print(_error);
      _transactions = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<bool> addTransaction({
    required String title,
    required double amount,
    required String category,
    required bool isIncome,
  }) async {
    final body = jsonEncode({
      'title': title,
      'amount': amount,
      'category': category,
      'isIncome': isIncome,
      'createdAt': DateTime.now().toIso8601String(),
    });
    
    _isLoading = true;
    notifyListeners();
    
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/transactions'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: body,
      );
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        // Refresh transactions after adding
        await fetchTransactions();
        return true;
      } else {
        _error = 'Failed to add transaction: ${response.statusCode}';
        return false;
      }
    } catch (e) {
      _error = 'Error adding transaction: $e';
      print(_error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Helper method to check if two dates are the same day
  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }
  
  // Get transactions for a specific day
  List<TransactionModel> getTransactionsForDay(DateTime day) {
    return _transactions.where((tx) {
      final created = tx.createdAt;
      return created != null && _isSameDay(created, day);
    }).toList();
  }
  
  // Get transactions for a date range
  List<TransactionModel> getTransactionsForDateRange(DateTime startDate, DateTime endDate) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
    
    return _transactions.where((tx) {
      final created = tx.createdAt;
      return created != null && 
             (created.isAtSameMomentAs(start) || created.isAfter(start)) &&
             (created.isAtSameMomentAs(end) || created.isBefore(end));
    }).toList();
  }
  
  // Add helper methods for home page calculations
  double getTotalExpenseForDateRange(DateTime startDate, DateTime endDate) {
    final transactions = getTransactionsForDateRange(startDate, endDate);
    return transactions
        .where((tx) => !(tx.isIncome ?? false))
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
  }
  
  double getTotalIncomeForDateRange(DateTime startDate, DateTime endDate) {
    final transactions = getTransactionsForDateRange(startDate, endDate);
    return transactions
        .where((tx) => tx.isIncome ?? false)
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
  }
  
  // Get today's transactions
  List<TransactionModel> getTransactionsForToday() {
    final today = DateTime.now();
    return getTransactionsForDay(today);
  }
  
  // Get today's totals
  double getTodayExpense() {
    return getTotalExpenseForDateRange(DateTime.now(), DateTime.now());
  }
  
  double getTodayIncome() {
    return getTotalIncomeForDateRange(DateTime.now(), DateTime.now());
  }
  
  List<TransactionModel> getRecentTransactions({int limit = 5}) {
    return _transactions.take(limit).toList();
  }
  
  // Get category-wise expenses for a date range
  Map<String, double> getCategoryExpenses(DateTime startDate, DateTime endDate) {
    final transactions = getTransactionsForDateRange(startDate, endDate);
    final categoryMap = <String, double>{};
    
    for (var tx in transactions) {
      if (!(tx.isIncome ?? false) && tx.category != null) {
        final category = tx.category!;
        final amount = tx.amount ?? 0;
        categoryMap[category] = (categoryMap[category] ?? 0) + amount;
      }
    }
    
    return categoryMap;
  }
  
  // Clear all transactions (for testing/reset)
  void clearTransactions() {
    _transactions = [];
    notifyListeners();
  }
  
  @override
  void dispose() {
    _transactionsStreamController.close();
    super.dispose();
  }
}