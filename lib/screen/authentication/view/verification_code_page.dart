import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/screen/authentication/view/reset_password_page.dart'; // Ensure correct path

@RoutePage()
class VerificationCodePage extends StatefulWidget {
  final String email;
  
  const VerificationCodePage({super.key, required this.email});

  @override
  State<VerificationCodePage> createState() => _VerificationCodePageState();
}

class _VerificationCodePageState extends State<VerificationCodePage> {
  final List<TextEditingController> controllers = List.generate(6, (index) => TextEditingController());
  final List<FocusNode> focusNodes = List.generate(6, (index) => FocusNode());
  bool isLoading = false;

  @override
  void dispose() {
    for (var controller in controllers) {
      controller.dispose();
    }
    for (var node in focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _otpCode => controllers.map((c) => c.text).join();

  Future<void> _handleVerify() async {
    final code = _otpCode;

    if (code.length < 6) {
      _showSnackBar("Please enter the full 6-digit code");
      return;
    }

    // MANUAL ROUTING FIX: 
    // We pass the email from this widget and the code from the controllers
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ResetPasswordPage(
          email: widget.email,
          otp: code,
        ),
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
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
            _header(colors, "Verify Your Email"),
            Expanded(
              child: SingleChildScrollView(
                child: _card(
                  colors,
                  child: Column(
                    children: [
                      _circleIcon(colors, Icons.email_outlined),
                      const SizedBox(height: 10),
                      Text(
                        "Verification Code",
                        style: TextStyle(
                          color: colors.primaryText, 
                          fontSize: 20, 
                          fontWeight: FontWeight.bold
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Please type the verification code sent to\n${widget.email}",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.primaryGrey, fontSize: 13),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(
                          6,
                          (index) => _otpBox(colors, controllers[index], focusNodes[index], index),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () {
                          // Logic for resending goes here
                        },
                        child: Text("Resend code", style: TextStyle(color: colors.primary)),
                      ),
                      const SizedBox(height: 20),
                      _primaryButton(colors, "Verify", _handleVerify),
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

  // ------------------------- UI COMPONENTS -------------------------

  Widget _otpBox(AppColors colors, TextEditingController controller, FocusNode focusNode, int index) {
    return SizedBox(
      width: 45,
      height: 55,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.number,
        maxLength: 1,
        textAlign: TextAlign.center,
        style: TextStyle(color: colors.primaryText, fontSize: 20, fontWeight: FontWeight.bold),
        onChanged: (value) {
          if (value.isNotEmpty && index < 5) {
            focusNodes[index + 1].requestFocus();
          } else if (value.isEmpty && index > 0) {
            focusNodes[index - 1].requestFocus();
          }
        },
        decoration: InputDecoration(
          counterText: "",
          filled: true,
          fillColor: colors.tileBG,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: colors.containerBG2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: colors.primary, width: 2),
          ),
        ),
      ),
    );
  }

  Widget _header(AppColors colors, String title) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28),
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [colors.primary, colors.premiumPurple]),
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
            style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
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
      decoration: BoxDecoration(shape: BoxShape.circle, color: colors.tileBG),
      child: Icon(icon, color: colors.primary, size: 32),
    );
  }

  Widget _primaryButton(AppColors colors, String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [colors.primary, colors.premiumPurple]),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 16)),
        ),
      ),
    );
  }
}