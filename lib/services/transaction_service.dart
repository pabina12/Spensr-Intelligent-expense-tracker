import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart'; // Ensure TransactionModel is imported or defined
import 'package:spensr/services/token_service.dart';

class TransactionService extends ChangeNotifier {
  static const String _baseUrl = 'http://10.0.2.2:5000/api';
  
  List<TransactionModel> _transactions = [];
  List<TransactionModel> get transactions => _transactions;
  
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  
  DateTime _lastUpdated = DateTime.now();
  DateTime get lastUpdated => _lastUpdated;
  
  final StreamController<List<TransactionModel>> _transactionsStreamController = 
      StreamController<List<TransactionModel>>.broadcast();
  Stream<List<TransactionModel>> get transactionsStream => 
      _transactionsStreamController.stream;
  
  String? _error;
  String? get error => _error;
  
  TransactionService() {
    fetchTransactions();
  }

  /// Clears all local data when a user logs out
  void clearData() {
    _transactions = [];
    _error = null;
    _transactionsStreamController.add([]);
    notifyListeners();
  }

  /// Alias for clearData to match your ViewModel naming
  void clearTransactions() {
    clearData();
  }
  
  /// Fetches transactions specifically for the logged-in user email
  Future<void> fetchTransactions() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      // Get current logged-in user's email
      final String? userEmail = await TokenService.getUserEmail();
      
      if (userEmail == null || userEmail.isEmpty) {
        _error = "User not logged in";
        _transactions = [];
        _transactionsStreamController.add([]);
        return;
      }

      // Pass email as a query parameter for backend filtering
      final response = await http.get(
        Uri.parse('$_baseUrl/transactions?email=$userEmail'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        _transactions = data.map((e) => TransactionModel.fromJson(e)).toList();
        
        // Sort: Newest first
        _transactions.sort((a, b) {
          final aDate = a.createdAt ?? DateTime(0);
          final bDate = b.createdAt ?? DateTime(0);
          return bDate.compareTo(aDate);
        });
        
        _lastUpdated = DateTime.now();
        _transactionsStreamController.add(_transactions);
      } else {
        _error = 'Failed to load transactions: ${response.statusCode}';
      }
    } catch (e) {
      _error = 'Error fetching transactions: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Adds a transaction tied to the current user's email
  Future<bool> addTransaction({
    required String title,
    required double amount,
    required String category,
    required String emoji,
    required bool isIncome,
  }) async {
    // Determine the correct email (try TokenService first, fallback to Firebase)
    final String? userEmail = (await TokenService.getUserEmail()) ?? 
                             FirebaseAuth.instance.currentUser?.email;

    if (userEmail == null || userEmail.isEmpty) {
      _error = "Session expired. Please login again.";
      notifyListeners();
      return false;
    }

    final body = jsonEncode({
      'email': userEmail,
      'title': title,
      'amount': amount,
      'category': category,
      'emoji': emoji,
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
        // Refresh the list immediately after successful add
        await fetchTransactions();
        return true;
      } else {
        _error = 'Failed to add transaction: ${response.statusCode}';
        return false;
      }
    } catch (e) {
      _error = 'Error adding transaction: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // --- Helper Methods ---

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }
  
  List<TransactionModel> getTransactionsForDay(DateTime day) {
    return _transactions.where((tx) {
      final created = tx.createdAt;
      return created != null && _isSameDay(created, day);
    }).toList();
  }
  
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
  
  double getTotalExpenseForDateRange(DateTime startDate, DateTime endDate) {
    return getTransactionsForDateRange(startDate, endDate)
        .where((tx) => !(tx.isIncome ?? false))
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
  }
  
  double getTotalIncomeForDateRange(DateTime startDate, DateTime endDate) {
    return getTransactionsForDateRange(startDate, endDate)
        .where((tx) => tx.isIncome ?? false)
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
  }
  
  List<TransactionModel> getTransactionsForToday() {
    return getTransactionsForDay(DateTime.now());
  }
  
  double getTodayExpense() => getTotalExpenseForDateRange(DateTime.now(), DateTime.now());
  double getTodayIncome() => getTotalIncomeForDateRange(DateTime.now(), DateTime.now());
  
  List<TransactionModel> getRecentTransactions({int limit = 5}) {
    return _transactions.take(limit).toList();
  }
  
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
  
  @override
  void dispose() {
    _transactionsStreamController.close();
    super.dispose();
  }
}