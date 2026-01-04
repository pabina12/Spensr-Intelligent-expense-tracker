import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthService {
  static const String baseUrl = "http://10.0.2.2:5000";

  Future<Map<String, dynamic>> signup(
    String name,
    String email,
    String password,
  ) async {
    final res = await http
        .post(
          Uri.parse("$baseUrl/api/auth/signup"),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({
            "name": name.trim(),
            "email": email.trim().toLowerCase(), // ✅ FIX
            "password": password.trim(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    return _parse(res);
  }

  Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final res = await http
        .post(
          Uri.parse("$baseUrl/api/auth/login"),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({
            "email": email.trim().toLowerCase(), // ✅ FIX
            "password": password.trim(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    return _parse(res);
  }

  Future<Map<String, dynamic>> verifyOtp(
    String email,
    String otp,
  ) async {
    final res = await http
        .post(
          Uri.parse("$baseUrl/api/auth/verify-otp"),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({
            "email": email.trim().toLowerCase(), // ✅ FIX
            "otp": otp.trim(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    return _parse(res);
  }

  Map<String, dynamic> _parse(http.Response res) {
    return {
      "status": res.statusCode,
      "data": jsonDecode(res.body),
    };
  }
}
