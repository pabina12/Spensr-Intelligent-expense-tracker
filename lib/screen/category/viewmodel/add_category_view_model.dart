import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:spensr/config/api_config.dart';
import 'package:spensr/services/token_service.dart';
import 'package:stacked/stacked.dart';

class AddCategoryViewModel extends BaseViewModel {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController emojiController = TextEditingController();
  final FocusNode titleFocusNode = FocusNode();
  final FocusNode emojiFocusNode = FocusNode();

  static final String _baseUrl = ApiConfig.baseUrl+'/api'; // Base URL for API calls

  bool _canAddCategory = false;
  bool get canAddCategory => _canAddCategory;

  /// Validates if the form is filled to enable the Save button
  void updateCanAddCategory() {
    _canAddCategory = titleController.text.trim().isNotEmpty &&
                      emojiController.text.trim().isNotEmpty;
    notifyListeners();
  }

  /// Sends the new category to the Node.js backend
  Future<void> onSaveCategoryPressed(BuildContext context) async {
    if (!canAddCategory) return;

    setBusy(true); // Shows loading indicator
    try {
      final String? userEmail = await TokenService.getUserEmail();
      
      if (userEmail == null) {
        _showSnackBar(context, "User session not found. Please login again.");
        return;
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/categories'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': userEmail,
          'title': titleController.text.trim(),
          'emoji': emojiController.text.trim(),
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (context.mounted) {
          Navigator.pop(context, true); // Pass 'true' to indicate success
        }
      } else {
        final errorData = jsonDecode(response.body);
        _showSnackBar(context, errorData['message'] ?? "Failed to save category");
      }
    } catch (e) {
      debugPrint("Error saving category: $e");
      _showSnackBar(context, "Connection error. Is the server running?");
    } finally {
      setBusy(false);
    }
  }

  void _showSnackBar(BuildContext context, String message) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    emojiController.dispose();
    titleFocusNode.dispose();
    emojiFocusNode.dispose();
    super.dispose();
  }
}

