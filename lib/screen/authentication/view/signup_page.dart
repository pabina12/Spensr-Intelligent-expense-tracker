import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:spensr/services/auth_service.dart';
import 'package:spensr/theme/app_colors.dart';

@RoutePage()
class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  bool isPasswordVisible = false;
  bool isConfirmPasswordVisible = false;
  bool agree = false;
  bool loading = false;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passController = TextEditingController();
  final confirmController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 36),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [colors.primary, colors.premiumPurple],
                  ),
                ),
                child: const Column(
                  children: [
                    Text(
                      "Spensr",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      "Get Started!",
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                decoration: BoxDecoration(
                  color: colors.containerBG,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        "Signup",
                        style: TextStyle(
                          color: colors.primaryText,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    _textLabel("Full Name *", colors),
                    _inputField(
                      controller: nameController,
                      hint: "Enter your full name",
                      colors: colors,
                    ),
                    const SizedBox(height: 16),

                    _textLabel("Email *", colors),
                    _inputField(
                      controller: emailController,
                      hint: "you123@gmail.com",
                      colors: colors,
                    ),
                    const SizedBox(height: 16),

                    _textLabel("Password *", colors),
                    _passwordField(
                      controller: passController,
                      visible: isPasswordVisible,
                      onToggle: () =>
                          setState(() => isPasswordVisible = !isPasswordVisible),
                      colors: colors,
                    ),
                    const SizedBox(height: 16),

                    _textLabel("Confirm Password *", colors),
                    _passwordField(
                      controller: confirmController,
                      visible: isConfirmPasswordVisible,
                      onToggle: () => setState(() =>
                          isConfirmPasswordVisible =
                              !isConfirmPasswordVisible),
                      colors: colors,
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Checkbox(
                          value: agree,
                          activeColor: colors.primary,
                          onChanged: (v) =>
                              setState(() => agree = v ?? false),
                        ),
                        Expanded(
                          child: Text(
                            "I agree to the terms & policy of Spensr",
                            style: TextStyle(
                              color: colors.primaryGrey,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    GestureDetector(
                      onTap: loading ? null : _signup,
                      child: Container(
                        width: double.infinity,
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              colors.primary,
                              colors.premiumPurple,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: loading
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  "Signup",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================= SIGNUP LOGIC =================
  Future<void> _signup() async {
    if (!agree) {
      _error("Please accept terms & policy");
      return;
    }

    if (passController.text != confirmController.text) {
      _error("Passwords do not match");
      return;
    }

    setState(() => loading = true);

    try {
      final res = await AuthService().signup(
        nameController.text.trim(),
        emailController.text.trim(),
        passController.text.trim(),
      );

      if (!mounted) return;

      if (res["status"] == 200) {
        _error("Signup successful. Verify OTP.");
        Navigator.pop(context);
      } else {
        _error(res["data"]["message"] ?? "Signup failed");
      }
    } catch (_) {
      _error("Server not reachable");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _error(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  // ================= UI HELPERS =================
  Widget _textLabel(String text, AppColors colors) {
    return Text(text,
        style: TextStyle(color: colors.primaryText, fontSize: 14));
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required AppColors colors,
  }) {
    return TextField(
      controller: controller,
      style: TextStyle(color: colors.primaryText),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: colors.secondaryGrey),
        filled: true,
        fillColor: colors.tileBG,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required bool visible,
    required Function onToggle,
    required AppColors colors,
  }) {
    return TextField(
      controller: controller,
      obscureText: !visible,
      style: TextStyle(color: colors.primaryText),
      decoration: InputDecoration(
        hintText: "Enter your password",
        filled: true,
        fillColor: colors.tileBG,
        suffixIcon: IconButton(
          icon: Icon(
            visible ? Icons.visibility : Icons.visibility_off,
            color: colors.primaryGrey,
          ),
          onPressed: () => onToggle(),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
