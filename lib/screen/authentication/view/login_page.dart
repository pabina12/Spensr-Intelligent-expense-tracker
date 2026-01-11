import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:spensr/screen/authentication/view/forget_password_page.dart';
import 'package:spensr/screen/bottom_navigation_screen.dart';
import 'package:spensr/services/auth_service.dart';
import 'package:spensr/services/token_service.dart';
import 'package:spensr/theme/app_colors.dart';

@RoutePage()
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  bool isLogin = true;
  bool isRememberMe = false;
  bool loading = false;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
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
              /// HEADER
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
                      style: TextStyle(
                        fontSize: 32,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Get Started!",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    )
                  ],
                ),
              ),

              /// CARD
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
                        isLogin ? "Login" : "Signup",
                        style: TextStyle(
                          color: colors.primaryText,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    if (!isLogin) ...[
                      inputField("Full Name", nameController, colors),
                      const SizedBox(height: 16),
                    ],

                    inputField("Email Address", emailController, colors),
                    const SizedBox(height: 16),

                    inputField("Password", passwordController, colors,
                        obscure: true),
                    const SizedBox(height: 16),

                    if (!isLogin) ...[
                      inputField(
                          "Confirm Password", confirmController, colors,
                          obscure: true),
                      const SizedBox(height: 16),
                    ],

                    if (isLogin)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Checkbox(
                                value: isRememberMe,
                                activeColor: colors.primary,
                                onChanged: (v) =>
                                    setState(() => isRememberMe = v ?? false),
                              ),
                              const Text(
                                "Remember Me",
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 13),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        const ForgotPasswordPage()),
                              );
                            },
                            child: Text(
                              "Forgot Password?",
                              style: TextStyle(
                                color: colors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),

                    const SizedBox(height: 14),

                    /// LOGIN / SIGNUP BUTTON
                    GestureDetector(
                      onTap: loading ? null : _handleAuth,
                      child: Container(
                        width: double.infinity,
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: loading
                              ? const CircularProgressIndicator(
                                  color: Colors.white)
                              : Text(
                                  isLogin ? "Login" : "Signup",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 26),

                    const Row(
                      children: [
                        Expanded(child: Divider(color: Colors.white24)),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text("Or Signup with",
                              style:
                                  TextStyle(color: Colors.white54)),
                        ),
                        Expanded(child: Divider(color: Colors.white24)),
                      ],
                    ),

                    const SizedBox(height: 22),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        circleIconButton(Icons.g_mobiledata, colors),
                        const SizedBox(width: 24),
                        circleIconButton(Icons.apple, colors),
                      ],
                    ),

                    const SizedBox(height: 26),

                    Center(
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => isLogin = !isLogin),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Text(
                              isLogin
                                  ? "Don’t have an account?"
                                  : "Already have an account?",
                              style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isLogin ? "Signup" : "Login",
                              style: TextStyle(
                                color: colors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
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
    );
  }

  /// ================= AUTH LOGIC =================
  Future<void> _handleAuth() async {
    setState(() => loading = true);

    try {
      if (isLogin) {
        final res = await AuthService().login(
          emailController.text.trim(),
          passwordController.text.trim(),
        );

        if (res["status"] == 200) {
          final token = res["data"]["data"]["accessToken"];
          await TokenService.save(token);

          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => BottomNavigationScreen()),
          );
        } else {
          _error(res["data"]["message"]);
        }
      } else {
        if (passwordController.text != confirmController.text) {
          _error("Passwords do not match");
          setState(() => loading = false);  // Stop loading on mismatch
          return;
        }

        final res = await AuthService().signup(
          nameController.text.trim(),
          emailController.text.trim(),
          passwordController.text.trim(),
        );

        if (res["status"] == 200) {
          _error("Signup successful. Verify OTP.");
          setState(() => isLogin = true);
        } else {
          _error(res["data"]["message"]);
        }
      }
    } catch (e) {
      // Handle any exceptions (network issues, unexpected errors)
      _error("An error occurred. Please try again.");
    } finally {
      // Ensure loading state is always reset
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  void _error(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  /// ================= UI HELPERS =================
  Widget inputField(
      String label, TextEditingController controller, AppColors colors,
      {bool obscure = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.black54,
            hintText: "Enter $label",
            hintStyle:
                const TextStyle(color: Colors.white38),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }

  Widget circleIconButton(IconData icon, AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.tileBG,
      ),
      child: Icon(icon, color: Colors.white, size: 30),
    );
  }
}
