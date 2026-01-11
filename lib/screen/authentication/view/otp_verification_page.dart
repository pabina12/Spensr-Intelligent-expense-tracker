import 'package:flutter/material.dart';
import 'package:spensr/screen/authentication/view/login_page.dart';
import 'package:spensr/services/auth_service.dart';
import 'package:spensr/theme/app_colors.dart';

// REMOVED @RoutePage()
class OtpVerificationPage extends StatefulWidget {
  final String email;
  const OtpVerificationPage({super.key, required this.email});

  @override
  State<OtpVerificationPage> createState() => _OtpVerificationPageState();
}

class _OtpVerificationPageState extends State<OtpVerificationPage> {
  final List<TextEditingController> controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> focusNodes = List.generate(6, (_) => FocusNode());
  bool loading = false;

  @override
  void dispose() {
    for (var c in controllers) c.dispose();
    for (var f in focusNodes) f.dispose();
    super.dispose();
  }

  Future<void> _verifyOtp() async {
    final otp = controllers.map((c) => c.text).join();
    if (otp.length != 6) return;

    setState(() => loading = true);
    try {
      final res = await AuthService().verifyOtp(widget.email, otp);
      if (res["status"] == 200) {
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginView()),
          (route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res["data"]?["message"] ?? "Invalid OTP")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error connecting to server")));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.backgroundColor,
      appBar: AppBar(title: const Text("Verify Email"), backgroundColor: colors.primary),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text("Enter code sent to ${widget.email}", textAlign: TextAlign.center),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(6, (i) => _otpBox(i, colors)),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: colors.primary, minimumSize: const Size(double.infinity, 50)),
              onPressed: loading ? null : _verifyOtp,
              child: loading ? const CircularProgressIndicator() : const Text("Verify"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _otpBox(int i, AppColors c) => SizedBox(
        width: 45,
        child: TextField(
          controller: controllers[i],
          focusNode: focusNodes[i],
          maxLength: 1,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(counterText: "", filled: true, fillColor: c.tileBG, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
          onChanged: (v) {
            if (v.isNotEmpty && i < 5) focusNodes[i + 1].requestFocus();
            if (v.isEmpty && i > 0) focusNodes[i - 1].requestFocus();
            if (v.isNotEmpty && i == 5) _verifyOtp();
          },
        ),
      );
}