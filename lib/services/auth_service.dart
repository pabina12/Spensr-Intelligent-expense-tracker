import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AuthService {
  // ── Emulator:        flutter run
  // ── Physical device: flutter run --dart-define=BASE_URL=http://YOUR_IP:5000
  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  // ─── SIGNUP ───────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> signup(
    String name,
    String email,
    String password,
  ) async {
    try {
      final res = await http
          .post(
            Uri.parse("$baseUrl/api/auth/signup"),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "name": name.trim(),
              "email": email.trim().toLowerCase(),
              "password": password.trim(),
            }),
          )
          .timeout(const Duration(seconds: 10));

      return _parse(res);
    } catch (e) {
      debugPrint("Signup error: $e");
      return _error(e.toString());
    }
  }

  // ─── LOGIN ────────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    try {
      final res = await http
          .post(
            Uri.parse("$baseUrl/api/auth/login"),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "email": email.trim().toLowerCase(),
              "password": password.trim(),
            }),
          )
          .timeout(const Duration(seconds: 10));

      return _parse(res);
    } catch (e) {
      debugPrint("Login error: $e");
      return _error(e.toString());
    }
  }

  // ─── VERIFY OTP ───────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> verifyOtp(
    String email,
    String otp,
  ) async {
    try {
      final res = await http
          .post(
            Uri.parse("$baseUrl/api/auth/verify-otp"),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "email": email.trim().toLowerCase(),
              "otp": otp.trim(),
            }),
          )
          .timeout(const Duration(seconds: 10));

      return _parse(res);
    } catch (e) {
      debugPrint("VerifyOtp error: $e");
      return _error(e.toString());
    }
  }

  // ─── GOOGLE SIGN IN ───────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> googleSignIn(String firebaseIdToken) async {
    try {
      final res = await http
          .post(
            Uri.parse("$baseUrl/api/auth/google"),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({"idToken": firebaseIdToken}),
          )
          .timeout(const Duration(seconds: 10));

      return _parse(res);
    } catch (e) {
      debugPrint("GoogleSignIn error: $e");
      return _error(e.toString());
    }
  }

  // ─── FORGOT PASSWORD ──────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> forgotPassword(String email) async {
    try {
      debugPrint("📡 Forgot password request → $baseUrl/api/auth/forgot-password");
      final res = await http
          .post(
            Uri.parse("$baseUrl/api/auth/forgot-password"),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({"email": email.trim().toLowerCase()}),
          )
          .timeout(const Duration(seconds: 10));

      return _parse(res);
    } catch (e) {
      debugPrint("ForgotPassword error: $e");
      return _error(e.toString());
    }
  }

  // ─── RESET PASSWORD ───────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      debugPrint("📡 Reset password request → $baseUrl/api/auth/reset-password");
      final res = await http
          .post(
            Uri.parse("$baseUrl/api/auth/reset-password"),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "email": email.trim().toLowerCase(),
              "otp": otp.trim(),
              "newPassword": newPassword.trim(),
            }),
          )
          .timeout(const Duration(seconds: 10));

      debugPrint("Reset response: ${res.statusCode} ${res.body}");
      return _parse(res);
    } catch (e) {
      debugPrint("ResetPassword error: $e");
      return _error(e.toString());
    }
  }

  // ─── GET TOKEN ────────────────────────────────────────────────────────────────
  static Future<String?> getToken() async {
    return null;
  }

  // ─── HELPERS ──────────────────────────────────────────────────────────────────
  Map<String, dynamic> _parse(http.Response res) {
    try {
      return {
        "status": res.statusCode,
        "data": jsonDecode(res.body),
      };
    } catch (_) {
      return {
        "status": res.statusCode,
        "data": {"message": res.body},
      };
    }
  }

  Map<String, dynamic> _error(String message) {
    return {
      "status": 500,
      "data": {"message": message},
    };
  }
}