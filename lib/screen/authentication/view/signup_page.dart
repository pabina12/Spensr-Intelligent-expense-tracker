import 'package:flutter/material.dart';
import 'package:spensr/common/services/auth_method.dart';
import 'package:spensr/common/utils/my_snackbar.dart';
import 'package:spensr/screen/authentication/view/otp_verification_page.dart';
import 'package:spensr/screen/bottom_navigation_screen.dart';
import 'package:spensr/services/auth_service.dart';
import 'package:spensr/theme/app_colors.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupViewState();
}

class _SignupViewState extends State<SignupPage> {
  // The Form Key acts like your Zod schema trigger
  final _formKey = GlobalKey<FormState>();
  
  bool loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  // --- Validation Logic (Our "Zod" Schema) ---
  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) return "Name is required";
    if (value.trim().length < 2) return "Name must be at least 2 characters";
    return null;
  }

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

  // --- Handlers ---
  Future<void> _handleSignup() async {
    // 1. Trigger the Validation Schema
    if (!_formKey.currentState!.validate()) {
      return; // Stop if validation fails
    }

    // 2. Extra Check: Confirm Password
    if (passwordController.text != confirmController.text) {
      _error("Passwords do not match");
      return;
    }

    setState(() => loading = true);

    try {
      final res = await AuthService().signup(
        nameController.text.trim(),
        emailController.text.trim(),
        passwordController.text.trim(),
      );

      if (res["status"] == 201) {
        if (!mounted) return;
        SnackbarUtils.showSuccess(context, "OTP sent to your email!");
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => OtpVerificationPage(email: emailController.text.trim()),
          ),
        );
      } else {
        _error(res["message"] ?? "Signup failed");
      }
    } catch (e) {
      _error("Connection error. Please try again.");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Form( // Wrap everything in a Form
            key: _formKey,
            child: Column(
              children: [
                // --- Header ---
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

                // --- Input Fields ---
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
                          "Signup",
                          style: TextStyle(color: colors.primaryText, fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      inputField("Full Name", nameController, colors, validator: _validateName),
                      const SizedBox(height: 16),
                      
                      inputField("Email Address", emailController, colors, validator: _validateEmail),
                      const SizedBox(height: 16),
                      
                      inputField(
                        "Password", 
                        passwordController, 
                        colors,
                        isPassword: true,
                        obscure: _obscurePassword,
                        onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
                        validator: _validatePassword,
                      ),
                      const SizedBox(height: 16),
                      
                      inputField(
                        "Confirm Password", 
                        confirmController, 
                        colors,
                        isPassword: true,
                        obscure: _obscureConfirm,
                        onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
                        validator: (val) => (val == null || val.isEmpty) ? "Please confirm password" : null,
                      ),
                      const SizedBox(height: 30),

                      // Signup Button
                      GestureDetector(
                        onTap: loading ? null : _handleSignup,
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
                                : const Text("Signup", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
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
                          circleIconButton(Icons.apple, colors, onPressed: signInWithApple),
                        ],
                      ),
                      const SizedBox(height: 26),
                      
                      Center(
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text("Already have an account?", style: TextStyle(color: Colors.white70, fontSize: 14)),
                              const SizedBox(width: 6),
                              Text("Login", style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold, fontSize: 14)),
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

  // --- Reusable Components ---

  Widget inputField(
    String label, 
    TextEditingController controller, 
    AppColors colors, 
    {bool obscure = false, bool isPassword = false, VoidCallback? onToggle, String? Function(String?)? validator}
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 6),
        TextFormField( // Changed from TextField to TextFormField
          controller: controller,
          obscureText: obscure,
          validator: validator, // Injected Zod-like validator
          autovalidateMode: AutovalidateMode.onUserInteraction, // Shows error as they type
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.black54,
            hintText: "Enter $label",
            hintStyle: const TextStyle(color: Colors.white38),
            errorStyle: const TextStyle(color: Colors.redAccent),
            suffixIcon: isPassword 
              ? IconButton(
                  icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, color: Colors.white38),
                  onPressed: onToggle,
                )
              : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.white10)),
          ),
        ),
      ],
    );
  }

  void _error(String msg) {
    if (!mounted) return;
    SnackbarUtils.showError(context, msg);
  }

  Widget circleIconButton(IconData icon, AppColors colors, {required Future<void> Function() onPressed}) {
    return InkWell(
      borderRadius: BorderRadius.circular(100),
      onTap: () async => await onPressed(),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(shape: BoxShape.circle, color: colors.tileBG),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }

  Future<void> signInWithApple() async {
    try { /* Apple logic */ } catch (e) { debugPrint("Apple Error: $e"); }
  }

  Future<void> _signInWithGoogle() async {
    try {
      final userCredential = await GoogleSignInService.signInWithGoogle();
      if (!mounted || userCredential == null) return;
      SnackbarUtils.showSuccess(context, "Welcome!");
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const BottomNavigationScreen()));
    } catch (e) {
      if (mounted) SnackbarUtils.showError(context, "Google login failed");
    }
  }
}