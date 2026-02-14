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
    // 4. Trigger Zod-style Validation
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final res = await AuthService().login(
        emailController.text.trim(),
        passwordController.text.trim(),
      );

      if (res["status"] == 200 || res["status"] == 201) {
        final data = res["data"];
        if (data != null && data["data"] != null && data["data"]["accessToken"] != null) {
          final token = data["data"]["accessToken"];
          final userEmail = emailController.text.trim();
          
          await TokenService.save(token);
          if (mounted) {
            // This wakes up the ProfileViewModel and fetches the name from MongoDB
            await Provider.of<ProfileViewModel>(context, listen: false).loadUserData();
          }
          try {
             await GoogleSignInService.updateTokenOnBackend(userEmail);
          } catch (e) {
             debugPrint("Minor: Failed to sync token: $e");
          }

          if (!mounted) return;
          _navigateAfterSuccess(userEmail); 
        } else {
          _error("Unexpected server response.");
        }
      } else {
        final errorMessage = res["data"]?["message"] ?? "Invalid email or password";
        _error(errorMessage);
      }
    } catch (e) {
      _error(e.toString().contains("SocketException") ? "No connection." : "Login failed.");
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
      final userCredential = await GoogleSignInService.signInWithGoogle();
      if (userCredential != null && mounted) {
        final userEmail = userCredential.user?.email;
        if (userEmail == null) return _error("Email not found.");

        SnackbarUtils.showSuccess(context, "Logged in as $userEmail");
        await GoogleSignInService.updateTokenOnBackend(userEmail);
        
        if (!mounted) return;
        if (widget.isFromPremium) {
          Navigator.pop(context, userEmail);
        } else {
          Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const BottomNavigationScreen()), (route) => false);
        }
      }
    } catch (e) {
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