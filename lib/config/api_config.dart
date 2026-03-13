class ApiConfig {
  // ── SWITCH HERE: '10.0.2.2' for emulator, '172.25.0.34' for physical ──
  static const bool _isPhysicalDevice = false;
  // ───────────────────────────────────────────────────────────────────────

  static const String baseUrl = _isPhysicalDevice
      ? 'http://172.25.0.34:5000'
      : 'http://10.0.2.2:5000';

  // Auth
  static const String login          = '$baseUrl/api/auth/login';
  static const String register       = '$baseUrl/api/auth/signup';
  static const String googleAuth     = '$baseUrl/api/auth/google';
  static const String verifyOtp      = '$baseUrl/api/auth/verify-otp';
  static const String profile        = '$baseUrl/api/auth/profile';
  static const String updateFcmToken = '$baseUrl/api/auth/update-fcm-token';
  static const String forgotPassword = '$baseUrl/api/auth/forgot-password';
  static const String resetPassword  = '$baseUrl/api/auth/reset-password';

  // Transactions
  static const String transactions   = '$baseUrl/api/transactions';

  // Payments
  static const String payment        = '$baseUrl/api/payment';
}