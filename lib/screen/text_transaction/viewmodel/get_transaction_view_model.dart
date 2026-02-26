import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:spensr/services/token_service.dart';

class TransactionModel {
  final String? id;
  final String? title;
  final double? amount;
  final String? category;
  final bool? isIncome;
  final DateTime? createdAt;

  TransactionModel({
    this.id,
    this.title,
    this.amount,
    this.category,
    this.isIncome,
    this.createdAt,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseCreatedAt;
    if (json['createdAt'] != null) {
      if (json['createdAt'] is String) {
        parseCreatedAt = DateTime.tryParse(json['createdAt']);
      } else if (json['createdAt'] is int) {
        // Handle timestamp from MongoDB (seconds to milliseconds)
        parseCreatedAt = DateTime.fromMillisecondsSinceEpoch(json['createdAt'] * 1000);
      } else if (json['createdAt'] is Map<String, dynamic>) {
        // Handle MongoDB's $date object
        final dateMap = json['createdAt'] as Map<String, dynamic>;
        if (dateMap['\$date'] != null) {
          final milliseconds = dateMap['\$date'] is String 
              ? int.tryParse(dateMap['\$date']) 
              : (dateMap['\$date'] as num?)?.toInt();
          if (milliseconds != null) {
            parseCreatedAt = DateTime.fromMillisecondsSinceEpoch(milliseconds);
          }
        }
      }
    }
    
    return TransactionModel(
      id: json['_id'] as String? ?? json['id'] as String?,
      title: json['title'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
      category: json['category'] as String?,
      isIncome: json['isIncome'] as bool?,
      createdAt: parseCreatedAt,
    );
  }
}

class GetTransactionViewModel extends ChangeNotifier {
  final List<String> days = ["S", "M", "T", "W", "T", "F", "S"];
  final List<String> fullDayNames = [
    "Sunday",
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
  ];

  List<TransactionModel> _transactions = [];
  List<TransactionModel> get transactions => _transactions;

  DateTime _currentWeekStart = _getStartOfWeek(DateTime.now());
  int? selectedDayIndex;

  DateTime get currentWeekStart => _currentWeekStart;
  DateTime get currentWeekEnd => _currentWeekStart.add(const Duration(days: 6));

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  static DateTime _getStartOfWeek(DateTime date) {
    // Ensure we're working with local time only (strip time component)
    final dateOnly = DateTime(date.year, date.month, date.day);
    // Adjust so Monday is first day of week
    final day = dateOnly.weekday;
    return dateOnly.subtract(Duration(days: day - 1));
  }

  void goToNextWeek() {
    _currentWeekStart = _currentWeekStart.add(const Duration(days: 7));
    selectedDayIndex = null;
    getSyncedTransactions();
  }

  void goToPreviousWeek() {
    _currentWeekStart = _currentWeekStart.subtract(const Duration(days: 7));
    selectedDayIndex = null;
    getSyncedTransactions();
  }

  void goToCurrentWeek() {
    _currentWeekStart = _getStartOfWeek(DateTime.now());
    selectedDayIndex = null;
    getSyncedTransactions();
  }

  void setSelectedDay(int? index) {
    selectedDayIndex = index;
    notifyListeners();
  }

  String get formattedWeekRange {
    final start = currentWeekStart;
    final end = currentWeekEnd;
    final startMonthName = _monthName(start.month);
    final endMonthName = _monthName(end.month);
    
    if (start.month == end.month) {
      return "${start.day}-${end.day} $startMonthName, ${start.year}";
    } else if (start.year == end.year) {
      return "${start.day} $startMonthName - ${end.day} $endMonthName, ${start.year}";
    } else {
      return "${start.day} $startMonthName ${start.year} - ${end.day} $endMonthName ${end.year}";
    }
  }

  String _monthName(int month) {
    const months = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month];
  }

  double get _maxTransactionAmountThisWeek {
    if (_transactions.isEmpty) return 1.0;
    double maxAmount = 0;
    for (int i = 0; i < 7; i++) {
      final date = _currentWeekStart.add(Duration(days: i));
      double dayTotal = 0;
      for (var tx in _transactions) {
        if (tx.createdAt != null && _isSameDay(tx.createdAt!, date)) {
          dayTotal += tx.amount ?? 0;
        }
      }
      if (dayTotal > maxAmount) maxAmount = dayTotal;
    }
    return maxAmount > 0 ? maxAmount : 1.0;
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }

  List<double> get expenseHeights {
    return List.generate(7, (index) {
      final date = _currentWeekStart.add(Duration(days: index));
      double dayExpenses = 0;
      for (var tx in _transactions) {
        if (tx.createdAt != null && 
            _isSameDay(tx.createdAt!, date) &&
            (tx.isIncome == false || tx.isIncome == null)) {
          dayExpenses += tx.amount ?? 0;
        }
      }
      const maxBarHeight = 100.0;
      final maxAmount = _maxTransactionAmountThisWeek;
      return maxAmount > 0 ? (dayExpenses / maxAmount) * maxBarHeight : 0;
    });
  }

  List<double> get incomeHeights {
    return List.generate(7, (index) {
      final date = _currentWeekStart.add(Duration(days: index));
      double dayIncome = 0;
      for (var tx in _transactions) {
        if (tx.createdAt != null && 
            _isSameDay(tx.createdAt!, date) &&
            tx.isIncome == true) {
          dayIncome += tx.amount ?? 0;
        }
      }
      const maxBarHeight = 100.0;
      final maxAmount = _maxTransactionAmountThisWeek;
      return maxAmount > 0 ? (dayIncome / maxAmount) * maxBarHeight : 0;
    });
  }

  // 👇 UPDATE THIS BASE URL TO YOUR ACTUAL BACKEND
  static const String _baseUrl = 'http://10.0.2.2:5000/api'; // For Android emulator
  // static const String _baseUrl = 'http://localhost:5000/api'; // For iOS simulator (use proxy or ngrok)
  // static const String _baseUrl = 'https://your-deployed-url.com/api'; // When deployed (e.g., Render, Railway)

  Future<void> getSyncedTransactions() async {
  _isBusy = true;
  notifyListeners();

  try {
    // 1. Get the current user's email
    final String? userEmail = await TokenService.getUserEmail();

    if (userEmail == null) {
      print('Error: User not logged in');
      _transactions = [];
      return;
    }

    // 2. Append the email to the URL as a query parameter
    final response = await http.get(
      Uri.parse('$_baseUrl/transactions?email=$userEmail'), 
      headers: {'Content-Type': 'application/json'},
    );
    
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      _transactions = data.map((e) => TransactionModel.fromJson(e)).toList();
      print('Success! Loaded ${_transactions.length} items for $userEmail');
    }
  } catch (e) {
    print('Network Error: $e');
  } finally {
    _isBusy = false;
    notifyListeners();
  }
}
  List<TransactionModel> get filteredTransactionsForSelectedDay {
    if (selectedDayIndex == null) return _transactions;
    final selectedDate = currentWeekStart.add(Duration(days: selectedDayIndex!));
    return _transactions.where((tx) {
      return tx.createdAt != null && _isSameDay(tx.createdAt!, selectedDate);
    }).toList();
  }

  double get totalExpense {
    final list = selectedDayIndex == null ? _transactions : filteredTransactionsForSelectedDay;
    return list.where((tx) => tx.isIncome == false || tx.isIncome == null)
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
  }

  double get totalIncome {
    final list = selectedDayIndex == null ? _transactions : filteredTransactionsForSelectedDay;
    return list.where((tx) => tx.isIncome == true)
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
  }

  double get balance {
    return totalIncome - totalExpense;
  }

  void initialize() {
    getSyncedTransactions();
  }
  // Inside GetTransactionViewModel class
void clearTransactions() {
  _transactions = []; // Use the actual name of your list variable (e.g., _items)
  var _error = null;
  notifyListeners(); // This tells the UI to refresh and show an empty screen
}
}