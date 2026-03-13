import 'package:flutter/material.dart';
import 'package:spensr/screen/authentication/view/login_page.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/services/auth_service.dart';

class ResetPasswordPage extends StatefulWidget {
  final String email;
  final String otp;

  const ResetPasswordPage({
    super.key,
    required this.email,
    required this.otp,
  });

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  bool showPass = false;
  bool showConfirm = false;
  bool isLoading = false;

  final passController = TextEditingController();
  final confirmController = TextEditingController();
  final AuthService _authService = AuthService();

  @override
  void dispose() {
    passController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  Future<void> _handleReset() async {
    final password = passController.text.trim();
    final confirm = confirmController.text.trim();

    if (password.isEmpty || confirm.isEmpty) {
      _showSnackBar("Please fill in all fields");
      return;
    }
    if (password != confirm) {
      _showSnackBar("Passwords do not match");
      return;
    }
    if (password.length < 6) {
      _showSnackBar("Password must be at least 6 characters");
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await _authService.resetPassword(
        email: widget.email,
        otp: widget.otp,
        newPassword: password,
      );

      // Debug: see exactly what your backend returns
      debugPrint("Reset response: $response");

      final status = response['status'];

      if (status == 200 || status == 201) {
        if (!mounted) return;
        _showSuccessDialog();
      } else {
        final msg = response['data']['message'] ?? "Reset failed";
        _showSnackBar(msg);
      }
    } catch (e) {
      debugPrint("Reset error: $e");
      _showSnackBar("Connection error: ${e.toString()}");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  void _showSuccessDialog() {
    final colors = AppColors.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.containerBG,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Success", style: TextStyle(color: colors.primaryText)),
        content: Text(
          "Your password has been updated. You can now log in with your new credentials.",
          style: TextStyle(color: colors.primaryGrey),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop(); // close dialog
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            child: Text("Go to Login", style: TextStyle(color: colors.primary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _header(colors, "Create new password"),
            Expanded(
              child: SingleChildScrollView(
                child: _card(
                  colors,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: _circleIcon(colors, Icons.security)),
                      const SizedBox(height: 14),
                      Center(
                        child: Text(
                          "Reset Your Password",
                          style: TextStyle(
                            color: colors.primaryText,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          "Your new password must be different than\nprevious password",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.primaryGrey),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text("New Password", style: TextStyle(color: colors.primaryText)),
                      const SizedBox(height: 6),
                      _passwordField(colors, passController, showPass, () {
                        setState(() => showPass = !showPass);
                      }),
                      const SizedBox(height: 16),
                      Text("Confirm Password", style: TextStyle(color: colors.primaryText)),
                      const SizedBox(height: 6),
                      _passwordField(colors, confirmController, showConfirm, () {
                        setState(() => showConfirm = !showConfirm);
                      }),
                      const SizedBox(height: 26),
                      _primaryButton(
                        colors,
                        isLoading ? "Updating..." : "Confirm",
                        _handleReset,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────── UI COMPONENTS ─────────────────────

  Widget _header(AppColors colors, String title) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 30),
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.primary, colors.premiumPurple],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.arrow_back, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            "Spensr",
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _card(AppColors colors, {required Widget child}) {
    return Transform.translate(
      offset: const Offset(0, -20),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: colors.containerBG,
          borderRadius: BorderRadius.circular(22),
        ),
        child: child,
      ),
    );
  }

  Widget _circleIcon(AppColors colors, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.tileBG,
      ),
      child: Icon(icon, color: colors.primary, size: 32),
    );
  }

  Widget _passwordField(
    AppColors colors,
    TextEditingController controller,
    bool visible,
    VoidCallback toggle,
  ) {
    return TextField(
      controller: controller,
      obscureText: !visible,
      style: TextStyle(color: colors.primaryText),
      decoration: InputDecoration(
        filled: true,
        fillColor: colors.tileBG,
        hintText: "Enter password",
        hintStyle: TextStyle(color: colors.secondaryGrey),
        suffixIcon: GestureDetector(
          onTap: toggle,
          child: Icon(
            visible ? Icons.visibility : Icons.visibility_off,
            color: colors.primaryGrey,
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.containerBG2),
        ),
      ),
    );
  }

  Widget _primaryButton(AppColors colors, String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Opacity(
        opacity: isLoading ? 0.6 : 1.0,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [colors.primary, colors.premiumPurple],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    text,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
          ),
        ),
      ),
    );
  }
}