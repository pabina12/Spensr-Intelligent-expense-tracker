import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import 'package:http/http.dart' as http;
import 'package:spensr/services/token_service.dart';

class Category {
  final String id; 
  final String title;
  final String emoji;
  final bool isCustom;

  Category({
    required this.id,
    required this.title,
    required this.emoji,
    required this.isCustom,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['_id'] ?? '', 
      title: json['title'] ?? 'Other',
      emoji: json['emoji'] ?? '📁',
      isCustom: json['isCustom'] ?? false,
    );
  }
}
class AddTransactionViewModel extends BaseViewModel {
  static const String _baseUrl = 'http://10.0.2.2:5000/api';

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
    final String? userEmail = await TokenService.getUserEmail();
    // Use .trim() to prevent hidden whitespace issues
    final cleanEmail = userEmail?.trim() ?? "";
    
    final response = await http.get(
      Uri.parse('$_baseUrl/categories?email=$cleanEmail'),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      _categories = data.map((item) => Category.fromJson(item)).toList();
      debugPrint('DEBUG: Found ${_categories.length} categories for $cleanEmail');
    }
  } catch (e) {
    debugPrint('Error: $e');
  } finally {
    setBusy(false);
    notifyListeners();
  }
}
  Future<void> onSaveTransactionPressed() async {
    return runBusyFuture(_onSaveTransactionPressed());
  }

  Future<void> _onSaveTransactionPressed() async {
    final title = transactionTitle.text.trim();
    final amountText = transactionAmount.text.trim();
    final amount = double.tryParse(amountText);
    final String? userEmail = await TokenService.getUserEmail();

    if (userEmail == null || amount == null || amount <= 0) return;

    // Use the logic we refined to find the correct emoji
    String selectedEmoji = isIncome ? "💰" : "💸"; 
    try {
      final matchedCategory = _categories.firstWhere(
        (c) => c.title?.toLowerCase().trim() == _selectedCategory.toLowerCase().trim(),
      );
      selectedEmoji = matchedCategory.emoji ?? selectedEmoji;
    } catch (_) {}

    final response = await http.post(
      Uri.parse('$_baseUrl/transactions'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': userEmail,
        'title': title,
        'amount': amount,
        'category': _selectedCategory,
        'emoji': selectedEmoji,
        'isIncome': isIncome,
        'createdAt': DateTime.now().toIso8601String(),
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      transactionTitle.clear();
      transactionAmount.clear();
      _selectedCategory = "";
      notifyListeners();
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
  // Inside AddTransactionViewModel

Future<void> deleteCategory(String id) async {
  final String? userEmail = await TokenService.getUserEmail();
  try {
    final response = await http.delete(
      Uri.parse('$_baseUrl/categories/$id?email=$userEmail'),
    );

    if (response.statusCode == 200) {
      // Refresh the list after deleting
      await fetchCategories();
    }
  } catch (e) {
    debugPrint('Delete Error: $e');
  }
}
}