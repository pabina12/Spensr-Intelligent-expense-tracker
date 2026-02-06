import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import 'package:http/http.dart' as http;

class Category {
  final int id;
  final String? title;
  final String? emoji;

  Category({
    required this.id,
    this.title,
    this.emoji,
  });
}

class AddTransactionViewModel extends BaseViewModel {
  // 👇 Same base URL as above
  static const String _baseUrl = 'http://10.0.2.2:5000/api'; // For Android emulator

  final FocusNode titleFocusNode = FocusNode();
  final FocusNode amountFocusNode = FocusNode();

  bool isIncome = false;
  final transactionTitle = TextEditingController();
  final transactionAmount = TextEditingController();

  String _selectedCategory = "";
  String get selectedCategory => _selectedCategory;

  void selectCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  List<Category> _categories = [];
  List<Category> get categories => _categories;

  bool get canAddTransaction =>
      transactionTitle.text.isNotEmpty &&
      transactionAmount.text.isNotEmpty &&
      selectedCategory.isNotEmpty;

  Future<void> fetchCategories() async {
    setBusy(true);
    try {
      await Future.delayed(Duration(milliseconds: 300));
      _categories = [
        Category(id: 1, title: 'Food', emoji: '🍕'),
        Category(id: 2, title: 'Transport', emoji: '🚗'),
        Category(id: 3, title: 'Shopping', emoji: '🛍️'),
        Category(id: 4, title: 'Entertainment', emoji: '🎬'),
        Category(id: 5, title: 'Education', emoji: '📚'),
        Category(id: 6, title: 'Healthcare', emoji: '🏥'),
        Category(id: 7, title: 'Salary', emoji: '💰'),
        Category(id: 8, title: 'Investment', emoji: '📈'),
        Category(id: 9, title: 'Rent', emoji: '🏠'),
        Category(id: 10, title: 'Utilities', emoji: '💡'),
        Category(id: 11, title: 'Travel', emoji: '✈️'),
        Category(id: 12, title: 'Other', emoji: '📁'),
      ];
      _categories.sort((a, b) => a.id.compareTo(b.id));
    } catch (e) {
      print('Error fetching categories: $e');
      _categories = [Category(id: 1, title: 'Other', emoji: '📁')];
    }
    setBusy(false);
    notifyListeners();
  }

  Future<void> onSaveTransactionPressed() async {
    return runBusyFuture(_onSaveTransactionPressed());
    
  }

  Future<void> _onSaveTransactionPressed() async {
    final title = transactionTitle.text.trim();
    final amountText = transactionAmount.text.trim();
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      print('Invalid amount: $amountText');
      return;
    }

    final body = jsonEncode({
      'title': title,
      'amount': amount,
      'category': selectedCategory,
      'isIncome': isIncome,
      // createdAt will be set by backend (optional to send)
    });

final response = await http.post(
      // 2. Combine to get /api/transactions
      Uri.parse('$_baseUrl/transactions'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'title': transactionTitle.text.trim(),
        'amount': double.tryParse(transactionAmount.text.trim()),
        'category': selectedCategory,
        'isIncome': isIncome,
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      transactionTitle.clear();
      transactionAmount.clear();
      _selectedCategory = "";
      notifyListeners();
    } else {
      print('Failed to add: ${response.statusCode}');
      throw Exception('Check if backend has POST /api/transactions');
    }
  }

  void onSignChange(bool value) {
    isIncome = value;
    notifyListeners();
  }

  @override
  void dispose() {
    titleFocusNode.dispose();
    amountFocusNode.dispose();
    transactionTitle.dispose();
    transactionAmount.dispose();
    super.dispose();
  }
}