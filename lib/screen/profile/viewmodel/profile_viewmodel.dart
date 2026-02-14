import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:spensr/services/token_service.dart';

class ProfileViewModel extends ChangeNotifier {
  String _name = "User";
  String _profileImage = 'https://i.pravatar.cc/150';
  bool _isPremium = false;
  bool _isLoading = false;

  String get name => _name;
  String get profileImage => _profileImage;
  bool get isPremium => _isPremium;
  bool get isLoading => _isLoading;

  // URL for Android Emulator (10.0.2.2). 
  // Ensure your backend has the /api/user/profile route defined.
  final String apiUrl = "http://10.0.2.2:5000/api/auth/profile";

  /// Fetches user data from both Firebase (if applicable) and MongoDB
  Future<void> loadUserData() async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. First, check Firebase for Google Sign-In users
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        _name = currentUser.displayName ?? _name;
        _profileImage = currentUser.photoURL ?? _profileImage;
        debugPrint("Firebase user detected: $_name");
      }

      // 2. Fetch official data from MongoDB using JWT Token
      final token = await TokenService.getToken();

      if (token != null && token.isNotEmpty) {
        debugPrint("Fetching profile with token: ${token.substring(0, 10)}...");
        
        final response = await http.get(
          Uri.parse(apiUrl),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        );

        if (response.statusCode == 200) {
          final decoded = json.decode(response.body);
          
          // MongoDB documents often return inside a 'data' or 'user' key from Express
          // We check multiple common structures to be safe
          final userData = decoded['data'] ?? decoded['user'] ?? decoded;

          // Update values if they exist in the response
          if (userData['name'] != null) {
            _name = userData['name'];
          }
          
          _profileImage = userData['profileImage'] ?? _profileImage;
          _isPremium = userData['isPremium'] ?? false;
          
          debugPrint("MongoDB Profile synced successfully: $_name");
        } else {
          debugPrint("Failed to load profile. Status: ${response.statusCode}");
          debugPrint("Error Body: ${response.body}");
        }
      } else {
        debugPrint("No auth token found in storage.");
      }
    } catch (e) {
      debugPrint("Exception occurred in loadUserData: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Reset profile to defaults on logout
  void clearProfile() {
    _name = "User";
    _profileImage = 'https://i.pravatar.cc/150';
    _isPremium = false;
    notifyListeners();
  }
}