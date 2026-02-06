import 'package:flutter/material.dart';
import 'package:spensr/common/services/auth_method.dart';
import 'package:spensr/screen/authentication/view/forget_password_page.dart';
import 'package:spensr/screen/authentication/view/signup_page.dart';
import 'package:spensr/screen/bottom_navigation_screen.dart';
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
  bool isRememberMe = false;
  bool loading = false;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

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
                        // ignore: deprecated_member_use
                        color: Colors.white.withOpacity(0.9),
                      ),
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
                        style: TextStyle(
                          color: colors.primaryText,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    inputField("Email Address", emailController, colors),
                    const SizedBox(height: 16),

                    inputField("Password", passwordController, colors,
                        obscure: true),
                    const SizedBox(height: 16),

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

                    GestureDetector(
                      onTap: loading ? null : _handleLogin,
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
                              : const Text(
                                  "Login",
                                  style: TextStyle(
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
                        circleIconButton(
                          Icons.g_mobiledata,
                          colors,
                          onPressed: _signInWithGoogle,
                        ),
                        const SizedBox(width: 24),
                        circleIconButton(
                          Icons.apple,
                          colors,
                          onPressed: () {}, // Apple not implemented
                        ),
                      ],
                    ),

                    const SizedBox(height: 26),

                    Center(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SignupPage(),
                            ),
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "Don’t have an account?",
                              style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "Signup",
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
void _navigateAfterSuccess(String email) {
    if (Navigator.canPop(context)) {
      // If we came from PremiumPage, go back with the email result
      Navigator.pop(context, email);
    } else {
      // If we opened Login normally, go to Home
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const BottomNavigationScreen()),
      );
    }
  }
Future<void> _handleLogin() async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      _error("Please fill in all fields");
      return;
    }

    setState(() => loading = true);

    try {
      final res = await AuthService().login(
        emailController.text.trim(),
        passwordController.text.trim(),
      );

      // Check for success status (200 or 201 depending on your API)
      if (res["status"] == 200 || res["status"] == 201) {
        final token = res["data"]["data"]["accessToken"];
        final userEmail = emailController.text.trim();
        
        await TokenService.save(token);
        
        // Ensure GoogleSignInService or your Auth Service updates the backend
        await GoogleSignInService.updateTokenOnBackend(userEmail);

        if (!mounted) return;
        
        // --- FIX IS HERE ---
        // Instead of hardcoding Navigator.push, use your helper logic
        _navigateAfterSuccess(userEmail); 
        // -------------------
        
      } else {
        _error(res["data"]["message"] ?? "Login failed");
      }
    } catch (e) {
      print("Login Error: $e");
      _error("An error occurred. Please try again.");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

Future<void> _signInWithGoogle() async {
  if (loading) return;
  setState(() => loading = true);

  try {
    final userCredential = await GoogleSignInService.signInWithGoogle();

    if (userCredential != null && mounted) {
      final userEmail = userCredential.user!.email!;
      SnackbarUtils.showSuccess(context, "User Logged in successfully");
      
      // Update backend token
      await GoogleSignInService.updateTokenOnBackend(userEmail);
      
      if (!mounted) return;

      // If we came from Premium, we MUST pop with the email result
      // This sends the email back to the 'await' in PremiumPage
      if (widget.isFromPremium) {
        Navigator.pop(context, userEmail);
      } else {
        // Otherwise, go to Home as normal
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const BottomNavigationScreen()),
          (route) => false,
        );
      }
    }
  } catch (e) {
    if (mounted) SnackbarUtils.showError(context, "Google login failed");
  } finally {
    if (mounted) setState(() => loading = false);
  }
}
  void _error(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget inputField(
      String label, TextEditingController controller, AppColors colors,
      {bool obscure = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.black54,
            hintText: "Enter $label",
            hintStyle: const TextStyle(color: Colors.white38),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }

  Widget circleIconButton(
    IconData icon,
    AppColors colors, {
    required VoidCallback onPressed,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(100),
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.tileBG,
        ),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }
}