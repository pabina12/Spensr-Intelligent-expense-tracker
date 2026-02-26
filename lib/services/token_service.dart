import 'package:shared_preferences/shared_preferences.dart';

class TokenService {
  static const String _tokenKey       = 'auth_token';
  static const String _verificationKey = 'email_verified';
  static const String _userEmailKey   = 'user_email';

  // ── Save token ─────────────────────────────────────────────────────────────
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    print('TokenService: Token saved successfully');
  }

  // Alias for legacy callers
  static Future<void> save(String token) async => saveToken(token);

  // ── Get token ──────────────────────────────────────────────────────────────
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // ── Check token exists ─────────────────────────────────────────────────────
  static Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // ── Verification status ────────────────────────────────────────────────────
  static Future<void> saveVerificationStatus(bool isVerified) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_verificationKey, isVerified);
  }

  static Future<bool> isVerified() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_verificationKey) ?? false;
  }

  // ── User email ─────────────────────────────────────────────────────────────
  static Future<void> saveUserEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userEmailKey, email);
    print('TokenService: Email saved successfully: $email');
  }

  static Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey);
  }

  // Alias for legacy callers
  static Future<String?> getEmail() async => getUserEmail();

  // ── Save Google Sign-In session ────────────────────────────────────────────
  // Call this after a successful POST /api/auth/google response.
  // Saves the JWT returned by the server so all future requests use it,
  // preventing the mismatch between Firebase UID and stored email.
  static Future<void> saveGoogleSession({
    required String token,
    required String email,
  }) async {
    await saveToken(token);
    await saveUserEmail(email);
    // Google users are always verified
    await saveVerificationStatus(true);
    print('TokenService: Google session saved for $email');
  }

  // ── Clear everything (call on logout) ─────────────────────────────────────
  // Always call this before FirebaseAuth.instance.signOut() to prevent
  // stale tokens causing 401s on the next login.
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_verificationKey);
    await prefs.remove(_userEmailKey);
    print('TokenService: All auth data cleared');
  }
}