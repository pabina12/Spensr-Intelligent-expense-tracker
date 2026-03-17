import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:spensr/config/api_config.dart';
import 'package:spensr/services/token_service.dart';

class ProfileViewModel extends ChangeNotifier {
  String _name         = "User";
  String _profileImage = 'https://i.pravatar.cc/150';
  bool   _isPremium    = false;
  bool   _isLoading    = false;
  String _email        = "";
  String _planName     = "No Plan";   // display label
  String _planKey      = "none";      // raw value from backend

  DateTime? _planExpiryDate;
  String    _timeLeft = "";
  Timer?    _countdownTimer;

  String get name         => _name;
  String get profileImage => _profileImage;
  bool   get isPremium    => _isPremium;
  bool   get isLoading    => _isLoading;
  String get email        => _email;
  String get planName     => _planName;
  String get planKey      => _planKey;
  String get timeLeft     => _timeLeft;

  // ── Maps backend enum → display label ──────────────────────────────────────
  static const Map<String, String> _planLabels = {
    'none':      'No Plan',
    'trial':     '7-Day Trial',
    'elite':     'Elite',
    'royal':     'Royal',
    'unlimited': 'Unlimited',
  };

  final String _apiUrl = '${ApiConfig.baseUrl}/api/auth/profile';

  // ── Load user data from backend ────────────────────────────────────────────
Future<void> loadUserData() async {
  _isLoading = true;
  notifyListeners();

  try {
    // ✅ Always use the JWT saved by YOUR server first
    String? token = await TokenService.getToken();

    if (token == null || token.isEmpty) {
      debugPrint("⚠️ No JWT found — user not logged in");
      _isLoading = false;
      notifyListeners();
      return;
    }

    // Get email from Firebase for display only (not for auth)
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      _email = firebaseUser.email ?? _email;
      if (_name == "User" && firebaseUser.displayName != null) {
        _name = firebaseUser.displayName!;
      }
    }

    final response = await http.get(
      Uri.parse(_apiUrl),
      headers: {
        'Authorization': 'Bearer $token', // ✅ JWT, not Firebase token
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final decoded  = json.decode(response.body);
      final userData = decoded['data'] ?? decoded['user'] ?? decoded;

      _name         = userData['name']         ?? _name;
      _profileImage = userData['profileImage'] ?? _profileImage;
      _email        = userData['email']        ?? _email;
      _planKey      = userData['plan']         ?? 'none';
      _planName     = _planLabels[_planKey]    ?? _planKey.toUpperCase();
      _isPremium    = userData['isPremium']    ?? false;

      final expiryRaw = userData['planExpiryDate'];
      if (expiryRaw != null) {
        _planExpiryDate = DateTime.parse(expiryRaw).toLocal();
        _startTimer();
      } else {
        _planExpiryDate = null;
        _timeLeft       = "";
        _countdownTimer?.cancel();
      }

      debugPrint("✅ Profile loaded | plan: $_planKey | isPremium: $_isPremium");
    } else {
      debugPrint("! Profile fetch failed: ${response.statusCode} ${response.body}");
    }
  } catch (e) {
    debugPrint("❌ loadUserData error: $e");
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}
  // ── Countdown timer ────────────────────────────────────────────────────────
  void _startTimer() {
    _countdownTimer?.cancel();
    _calculateTimeRemaining();
    // Tick every minute (sufficient for d/h/m display)
    _countdownTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _calculateTimeRemaining();
    });
  }

  void _calculateTimeRemaining() {
    // Unlimited plan — no countdown
    if (_planExpiryDate == null || _planKey == 'unlimited') {
      _timeLeft = "";
      notifyListeners();
      return;
    }

    final diff = _planExpiryDate!.difference(DateTime.now());

    if (diff.isNegative) {
      // Plan just expired
      _timeLeft  = "Expired";
      _isPremium = false;
      _planKey   = "none";
      _planName  = "No Plan";
      _countdownTimer?.cancel();
    } else if (diff.inDays > 0) {
      _timeLeft = "${diff.inDays}d left";
    } else if (diff.inHours > 0) {
      _timeLeft = "${diff.inHours}h left";
    } else {
      _timeLeft = "${diff.inMinutes}m left";
    }

    notifyListeners();
  }

  // ── Called after successful purchase so UI refreshes immediately ───────────
  Future<void> refreshAfterPurchase() async {
    await loadUserData();
  }

  // ── Logout cleanup ─────────────────────────────────────────────────────────
  void clearProfile() {
    _countdownTimer?.cancel();
    _name         = "User";
    _profileImage = 'https://i.pravatar.cc/150';
    _isPremium    = false;
    _planKey      = "none";
    _planName     = "No Plan";
    _email        = "";
    _timeLeft     = "";
    _planExpiryDate = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}
