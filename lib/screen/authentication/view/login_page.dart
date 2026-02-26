import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/common/services/auth_method.dart';
import 'package:spensr/screen/authentication/view/forget_password_page.dart';
import 'package:spensr/screen/authentication/view/signup_page.dart';
import 'package:spensr/screen/bottom_navigation_screen.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/services/auth_service.dart';
import 'package:spensr/services/token_service.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/common/utils/my_snackbar.dart';

class LoginPage extends StatefulWidget {
  final bool isFromPremium;
  const LoginPage({super.key, this.isFromPremium = false});

  @override
  State<LoginPage> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginPage> {
  // 1. Form Key for Zod-style validation
  final _formKey = GlobalKey<FormState>();
  
  bool isRememberMe = false;
  bool loading = false;
  
  // 2. State for Password Visibility
  bool _obscurePassword = true;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // --- Validation Schema (Zod logic) ---
  String? _validateEmail(String? value) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (value == null || value.trim().isEmpty) return "Email is required";
    if (!emailRegex.hasMatch(value.trim())) return "Enter a valid email address";
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return "Password is required";
    if (value.length < 6) return "Min. 6 characters required";
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Form( // 3. Wrapped in Form
            key: _formKey,
            child: Column(
              children: [
                Container(
                  height: 170,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colors.primary, colors.premiumPurple],
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Spensr",
                        style: TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Get Started!",
                        style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.9)),
                      )
                    ],
                  ),
                ),

                Container(
                  width: double.infinity,
                  transform: Matrix4.translationValues(0, -25, 0),
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Text(
                          "Login",
                          style: TextStyle(color: colors.primaryText, fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Email Field with Validation
                      inputField(
                        "Email Address", 
                        emailController, 
                        colors, 
                        validator: _validateEmail
                      ),
                      const SizedBox(height: 16),

                      // Password Field with Toggle Eye and Validation
                      inputField(
                        "Password", 
                        passwordController, 
                        colors,
                        obscure: _obscurePassword,
                        isPassword: true,
                        validator: _validatePassword,
                        onToggleEye: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Checkbox(
                                value: isRememberMe,
                                activeColor: colors.primary,
                                onChanged: (v) => setState(() => isRememberMe = v ?? false),
                              ),
                              const Text("Remember Me", style: TextStyle(color: Colors.white70, fontSize: 13)),
                            ],
                          ),
                          GestureDetector(
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordPage())),
                            child: Text(
                              "Forgot Password?",
                              style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      GestureDetector(
                        onTap: loading ? null : _handleLogin,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: loading
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text("Login", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ),
                      ),

                      const SizedBox(height: 26),
                      const Row(
                        children: [
                          Expanded(child: Divider(color: Colors.white24)),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text("Or Signup with", style: TextStyle(color: Colors.white54)),
                          ),
                          Expanded(child: Divider(color: Colors.white24)),
                        ],
                      ),

                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          circleIconButton(Icons.g_mobiledata, colors, onPressed: _signInWithGoogle),
                          const SizedBox(width: 24),
                          circleIconButton(Icons.apple, colors, onPressed: () {}),
                        ],
                      ),

                      const SizedBox(height: 26),
                      Center(
                        child: GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignupPage())),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text("Don’t have an account?", style: TextStyle(color: Colors.white70, fontSize: 14)),
                              const SizedBox(width: 6),
                              Text(
                                "Signup",
                                style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Login Handler ---
Future<void> _handleLogin() async {
  if (!_formKey.currentState!.validate()) return;

  setState(() => loading = true);

  try {
    final res = await AuthService().login(
      emailController.text.trim(),
      passwordController.text.trim(),
    );

    final int statusCode = res["status"];
    final dynamic responseData = res["data"];

    switch (statusCode) {
      // Inside _handleLogin switch (statusCode)
case 200:
case 201:
  if (responseData != null && responseData["data"] != null) {
    final token = responseData["data"]["accessToken"];
    final userEmail = emailController.text.trim();
    final password = passwordController.text.trim(); // Get password for Firebase

    // 1. Save local session data
    await TokenService.save(token);
    await TokenService.saveUserEmail(userEmail);

    // 2. CRITICAL: Sign into Firebase so StreamBuilder detects the user
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: userEmail,
        password: password,
      );
    } catch (firebaseError) {
      debugPrint("Firebase Auth Sync Error: $firebaseError");
      // Note: If your backend and Firebase aren't synced, 
      // you may need to handle user creation here.
    }

    if (mounted) {
      // 3. Fetch profile (Populates the "Hey, User" name)
      await Provider.of<ProfileViewModel>(context, listen: false).loadUserData();
      
      // 4. Navigate
      _navigateAfterSuccess(userEmail);

      // 5. Sync FCM (Non-blocking)
      GoogleSignInService.updateTokenOnBackend(userEmail).catchError((e) {
        debugPrint("Non-critical FCM Sync error: $e");
      });
    }
  } else {
          _error("Server error: Missing session data.");
        }
        break;

      case 401:
        _error("Incorrect password. Please try again.");
        passwordController.clear(); 
        break;

      case 404:
        _error("No account found with this email.");
        break;

      case 429:
        _error("Too many attempts. Please wait a moment.");
        break;

      case 500:
        _error("Server error. Please try again later.");
        break;

      default:
        // Use the message from your backend if it exists
        String backendMsg = responseData is Map ? (responseData["message"] ?? "") : "";
        _error(backendMsg.isNotEmpty ? backendMsg : "Login failed ($statusCode)");
    }
  } catch (e) {
    debugPrint("Login Exception: $e");
    if (e.toString().contains("SocketException")) {
      _error("No internet connection.");
    } else {
      _error("Something went wrong. Please try again.");
    }
  } finally {
    if (mounted) setState(() => loading = false);
  }
}
  void _navigateAfterSuccess(String email) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context, email);
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const BottomNavigationScreen()));
    }
  }

  void _error(String msg) {
    if (!mounted) return;
    SnackbarUtils.showError(context, msg);
  }

  // --- Google Sign In ---

   Future<void> _signInWithGoogle() async {
  if (loading) return;
  setState(() => loading = true);
  try {
    // 1. Sign in with Google via Firebase
    final userCredential = await GoogleSignInService.signInWithGoogle();
    if (userCredential == null || !mounted) return;

    final user = userCredential.user;
    if (user == null) return;

    final userEmail = user.email;
    if (userEmail == null) return;

    // 2. Get fresh Firebase ID token
    final firebaseIdToken = await user.getIdToken(true);
    debugPrint('🔑 Got Firebase ID token, sending to server...');

    // 3. Exchange Firebase token for YOUR server's JWT
    final res = await AuthService().googleSignIn(firebaseIdToken!);
debugPrint('🔍 FULL SERVER RESPONSE: ${res.toString()}');

    if (res["status"] == 200) {
      final jwt = res["data"]["data"]["accessToken"];
      
      if (jwt == null) {
        _error("Server did not return a token.");
        return;
      }

      // 4. ✅ Save YOUR server's JWT (not the Firebase token)
      await TokenService.saveGoogleSession(
        token: jwt,
        email: userEmail,
      );
      debugPrint('✅ JWT saved: ${jwt.substring(0, 20)}...');

      if (!mounted) return;

      // 5. Load profile and navigate
      await Provider.of<ProfileViewModel>(context, listen: false).loadUserData();

      if (widget.isFromPremium) {
        Navigator.pop(context, userEmail);
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const BottomNavigationScreen()),
          (route) => false,
        );
      }

      // 6. Sync FCM token (non-blocking, best-effort)
      GoogleSignInService.updateTokenOnBackend(userEmail).catchError((e) {
        debugPrint("Non-critical FCM sync error: $e");
      });

    } else {
      debugPrint('❌ Server rejected token: ${res["data"]}');
      _error("Google Sign In failed. Please try again.");
    }

  } catch (e) {
    debugPrint("Google Sign In Exception: $e");
    _error("Google login failed.");
  } finally {
    if (mounted) setState(() => loading = false);
  }
} 

  // --- Updated Input Field Widget ---
  Widget inputField(
    String label, 
    TextEditingController controller, 
    AppColors colors, 
    {bool obscure = false, bool isPassword = false, VoidCallback? onToggleEye, String? Function(String?)? validator}
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 6),
        TextFormField( // Changed to TextFormField
          controller: controller,
          obscureText: obscure,
          validator: validator, // Hook up validator
          autovalidateMode: AutovalidateMode.onUserInteraction, // Zod-style instant feedback
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.black54,
            hintText: "Enter $label",
            hintStyle: const TextStyle(color: Colors.white38),
            errorStyle: const TextStyle(color: Colors.redAccent),
            // The Eye Icon Logic
            suffixIcon: isPassword 
              ? IconButton(
                  icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, color: Colors.white38),
                  onPressed: onToggleEye,
                )
              : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.white10),
            ),
          ),
        ),
      ],
    );
  }

  Widget circleIconButton(IconData icon, AppColors colors, {required VoidCallback onPressed}) {
    return InkWell(
      borderRadius: BorderRadius.circular(100),
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(shape: BoxShape.circle, color: colors.tileBG),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }
}