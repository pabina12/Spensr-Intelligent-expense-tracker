import 'package:flutter/material.dart';
import 'login_page.dart';
import 'package:spensr/services/auth_service.dart';
import 'package:spensr/theme/app_colors.dart';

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
  void initState() {
    super.initState();
    print("✅ OTP Page initialized for email: ${widget.email}");
  }

  @override
  void dispose() {
    print("OTP Page disposed");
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
        // ✅ Navigate to login manually
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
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
    print("🔄 OTP Page building...");
    
    // Safety check
    if (widget.email.isEmpty) {
      print("❌ OTP Page: Email is empty!");
      return Scaffold(
        appBar: AppBar(title: const Text("Error")),
        body: const Center(child: Text("Email not provided")),
      );
    }

    try {
      final colors = AppColors.of(context);
      return Scaffold(
        backgroundColor: colors.backgroundColor,
        appBar: AppBar(
          title: const Text("Verify Email"), 
          backgroundColor: colors.primary,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Icon(
                Icons.verified_user,
                size: 80,
                color: colors.primary,
              ),
              const SizedBox(height: 20),
              Text(
                "Verify Your Email",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Enter the 6-digit code sent to",
                style: TextStyle(
                  fontSize: 16,
                  color: colors.secondaryGrey,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                widget.email,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 40),
              
              // OTP Input Boxes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(6, (i) => _otpBox(i, colors)),
              ),
              
              const SizedBox(height: 40),
              
              // Verify Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: loading ? null : _verifyOtp,
                  child: loading 
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          "Verify",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Resend OTP option
              TextButton(
                onPressed: loading ? null : () {
                  // TODO: Implement resend OTP
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Resend OTP")),
                  );
                },
                child: Text(
                  "Didn't receive code? Resend",
                  style: TextStyle(color: colors.primary),
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      print("❌ OTP Page build error: $e");
      return Scaffold(
        appBar: AppBar(title: const Text("Error")),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 60, color: Colors.red),
              const SizedBox(height: 20),
              Text("Error loading OTP page: $e"),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Go Back"),
              ),
            ],
          ),
        ),
      );
    }
  }

  Widget _otpBox(int i, AppColors c) => SizedBox(
        width: 50,
        height: 60,
        child: TextField(
          controller: controllers[i],
          focusNode: focusNodes[i],
          maxLength: 1,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: c.primaryText,
          ),
          decoration: InputDecoration(
            counterText: "",
            filled: true,
            fillColor: c.tileBG,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: c.primary, width: 2),
            ),
          ),
          onChanged: (v) {
            if (v.isNotEmpty && i < 5) {
              focusNodes[i + 1].requestFocus();
            }
            if (v.isEmpty && i > 0) {
              focusNodes[i - 1].requestFocus();
            }
            if (v.isNotEmpty && i == 5) {
              FocusScope.of(context).unfocus();
              _verifyOtp();
            }
          },
        ),
      );
}