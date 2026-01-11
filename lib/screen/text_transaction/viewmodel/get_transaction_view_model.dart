import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class TransactionModel {
  final String? id;
  final String? title;
  final double? amount;
  final String? category;
  final bool? isIncome;
  final String? createdAt;

  TransactionModel({
    this.id,
    this.title,
    this.amount,
    this.category,
    this.isIncome,
    this.createdAt,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['_id'] as String?,
      title: json['title'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
      category: json['category'] as String?,
      isIncome: json['isIncome'] as bool?,
      createdAt: json['createdAt'] as String?,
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
  DateTime get currentWeekEnd => _currentWeekStart.add(Duration(days: 6));

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  static DateTime _getStartOfWeek(DateTime date) {
    final day = date.weekday % 7; // Sunday = 0
    return DateTime(date.year, date.month, date.day - day);
  }

  void goToNextWeek() {
    final now = DateTime.now();
    final startOfToday = _getStartOfWeek(now);
    final nextWeek = _currentWeekStart.add(Duration(days: 7));
    if (!nextWeek.isAfter(startOfToday)) {
      _currentWeekStart = nextWeek;
      selectedDayIndex = null;
      getSyncedTransactions();
    }
  }

  void goToPreviousWeek() {
    _currentWeekStart = _currentWeekStart.subtract(Duration(days: 7));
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
    final monthName = _monthName(start.month);
    return "${start.day}-${end.day} $monthName, ${start.year}";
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
        final created = DateTime.tryParse(tx.createdAt ?? '');
        if (created != null &&
            created.year == date.year &&
            created.month == date.month &&
            created.day == date.day) {
          dayTotal += tx.amount ?? 0;
        }
      }
      if (dayTotal > maxAmount) maxAmount = dayTotal;
    }
    return maxAmount > 0 ? maxAmount : 1.0;
  }

  List<double> get expenseHeights {
    return List.generate(7, (index) {
      final date = _currentWeekStart.add(Duration(days: index));
      double dayExpenses = 0;
      for (var tx in _transactions) {
        final created = DateTime.tryParse(tx.createdAt ?? '');
        if (created != null &&
            created.year == date.year &&
            created.month == date.month &&
            created.day == date.day &&
            tx.isIncome == false) {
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
        final created = DateTime.tryParse(tx.createdAt ?? '');
        if (created != null &&
            created.year == date.year &&
            created.month == date.month &&
            created.day == date.day &&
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
      final response = await http.get(Uri.parse('$_baseUrl/transactions'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        _transactions = data.map((e) => TransactionModel.fromJson(e)).toList();
      } else {
        throw Exception('Failed to load transactions: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching transactions: $e');
      _transactions = [];
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  List<TransactionModel> get filteredTransactionsForSelectedDay {
    if (selectedDayIndex == null) return _transactions;
    final selectedDate = currentWeekStart.add(Duration(days: selectedDayIndex!));
    return _transactions.where((tx) {
      final created = DateTime.tryParse(tx.createdAt ?? '');
      return created != null &&
          created.year == selectedDate.year &&
          created.month == selectedDate.month &&
          created.day == selectedDate.day;
    }).toList();
  }

  double get totalExpense {
    final list = selectedDayIndex == null ? _transactions : filteredTransactionsForSelectedDay;
    return list.where((tx) => tx.isIncome == false).fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
  }

  double get totalIncome {
    final list = selectedDayIndex == null ? _transactions : filteredTransactionsForSelectedDay;
    return list.where((tx) => tx.isIncome == true).fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
  }

  void initialize() {
    getSyncedTransactions();
  }
}