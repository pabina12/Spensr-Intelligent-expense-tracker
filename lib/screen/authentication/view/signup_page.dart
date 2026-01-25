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
                        style: TextStyle(
                          color: colors.primaryText,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    inputField("Full Name", nameController, colors),
                    const SizedBox(height: 16),

                    inputField("Email Address", emailController, colors),
                    const SizedBox(height: 16),

                    inputField("Password", passwordController, colors,
                        obscure: true),
                    const SizedBox(height: 16),

                    inputField(
                        "Confirm Password", confirmController, colors,
                        obscure: true),
                    const SizedBox(height: 16),

                    const SizedBox(height: 14),

                    GestureDetector(
                      onTap: loading ? null : _handleSignup,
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
                                  "Signup",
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
                        circleIconButton(Icons.g_mobiledata, colors,onPressed:() async{ 
                          await _signInWithGoogle();
                        }),
                        const SizedBox(width: 24),
                        circleIconButton(Icons.apple, colors, onPressed: () async{ 
                          await signInWithApple();
                         }),
                      ],
                    ),

                    const SizedBox(height: 26),

                    Center(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "Already have an account?",
                              style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "Login",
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

Future<void> _handleSignup() async {
  setState(() => loading = true);

  try {
    if (passwordController.text != confirmController.text) {
      _error("Passwords do not match");
      return;
    }

    final res = await AuthService().signup(
      nameController.text.trim(),
      emailController.text.trim(),
      passwordController.text.trim(),
    );
    print("Signup Response: $res");
    // Backend returns 201 on success
    if (res["status"] == 201) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => OtpVerificationPage(
              email: emailController.text.trim(),
            ),
          ),
        );
      }
    } else {
      final msg = res["message"] ?? "Signup failed";
      _error(msg);
    }
  } catch (e) {
    _error("An error occurred. Please try again.");
  } finally {
    if (mounted) {
      setState(() => loading = false);
    }
  }
}

  void _error(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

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

Widget circleIconButton(
  IconData icon,
  AppColors colors, {
  required Future<void> Function() onPressed,
}) {
  return InkWell(
    borderRadius: BorderRadius.circular(100),
    onTap: () async {
      await onPressed();
    },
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

Future<void> signInWithApple() async {
  try {
    // Apple sign-in logic here
  } catch (e) {
    debugPrint("Apple sign-in failed: $e");
  }
}

// ignore: unused_element
Future<void> _signInWithGoogle() async {
  try {
    setState(() {
    });

    final userCredential =
        await GoogleSignInService.signInWithGoogle();

    if (!mounted) return;

    if (userCredential != null) {

      SnackbarUtils.showSuccess(context, "User signed in successfully");

      await Future.delayed(const Duration(milliseconds: 1000));

      Navigator.pushReplacement(
        // ignore: use_build_context_synchronously
        context,
        MaterialPageRoute(
          builder: (_) => const BottomNavigationScreen(),
        ),
      );

      debugPrint(
        'User signed in: ${userCredential.user?.displayName}',
      );
    }
  } catch (e) {
    if (!mounted) return;

    SnackbarUtils.showError(
      context,
      "Google login failed",
    );

    debugPrint('Google sign-in error: $e');
  } finally {
    if (mounted) {
      setState(() {
      });
    }
  }
}
}