import 'package:flutter/material.dart';
import 'package:spensr/common/services/auth_method.dart';
import 'package:spensr/common/utils/my_snackbar.dart';
import 'package:spensr/screen/authentication/view/otp_verification_page.dart';
import 'package:spensr/screen/bottom_navigation_screen.dart';
import 'package:spensr/services/auth_service.dart';
import 'package:spensr/common/ui/auth_page_layout.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:spensr/services/notification_service.dart';
import 'package:spensr/services/token_service.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/screen/profile/viewmodel/notification_viewmodel.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupViewState();
}

class _SignupViewState extends State<SignupPage> {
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

  String _parseErrorMessage(Map<String, dynamic> res) {
    final data = res["data"] as Map<String, dynamic>? ?? {};
    final message = (data["message"] ?? "").toString().toLowerCase();

    if (message.contains("already") || message.contains("duplicate") || message.contains("exist")) {
      return "An account with this email already exists";
    }
    if (message.contains("not found") || message.contains("no user")) {
      return "No account found with this email";
    }
    if (message.contains("timeout") || message.contains("connection") || message.contains("timed out")) {
      return "Connection failed. Please try again.";
    }
    return data["message"] ?? "Signup failed. Please try again.";
  }

  Future<void> _handleSignup() async {
    if (!_formKey.currentState!.validate()) return;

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
        _error(_parseErrorMessage(res));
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

    return AuthPageLayout(
      title: 'Signup',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AuthTextField(
              label: 'Full Name',
              controller: nameController,
              validator: _validateName,
            ),
            const SizedBox(height: 16),
            AuthTextField(
              label: 'Email Address',
              controller: emailController,
              validator: _validateEmail,
            ),
            const SizedBox(height: 16),
            AuthTextField(
              label: 'Password',
              controller: passwordController,
              isPassword: true,
              obscure: _obscurePassword,
              onToggleEye: () => setState(() => _obscurePassword = !_obscurePassword),
              validator: _validatePassword,
            ),
            const SizedBox(height: 16),
            AuthTextField(
              label: 'Confirm Password',
              controller: confirmController,
              isPassword: true,
              obscure: _obscureConfirm,
              onToggleEye: () => setState(() => _obscureConfirm = !_obscureConfirm),
              validator: (val) =>
                  (val == null || val.isEmpty) ? 'Please confirm password' : null,
            ),
            const SizedBox(height: 30),
            AuthPrimaryButton(
              label: 'Signup',
              loading: loading,
              onPressed: _handleSignup,
            ),
            const SizedBox(height: 26),
            Row(
              children: [
                Expanded(child: Divider(color: colors.divider)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('Or Sign up with', style: TextStyle(color: colors.subtitleText)),
                ),
                Expanded(child: Divider(color: colors.divider)),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                circleIconButton(Icons.g_mobiledata, colors, onPressed: _signInWithGoogle),
              ],
            ),
            const SizedBox(height: 26),
            Center(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Already have an account?', style: TextStyle(color: colors.subtitleText, fontSize: 14)),
                    const SizedBox(width: 6),
                    Text('Login', style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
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
        child: Icon(icon, color: colors.primaryText, size: 30),
      ),
    );
  }

  Future<void> _signInWithGoogle() async {
    setState(() => loading = true);
    try {
      final userCredential = await GoogleSignInService.signInWithGoogle();
      if (!mounted || userCredential == null) return;

      final user = userCredential.user;
      if (user == null) return;

      final userEmail = user.email;
      if (userEmail == null) return;

      final firebaseIdToken = await user.getIdToken(true);
      final res = await AuthService().googleSignIn(firebaseIdToken!);

      if (!mounted) return;

      if (res["status"] == 200) {
        final jwt = res["data"]["data"]["accessToken"];
        if (jwt == null) {
          _error("Server did not return a token.");
          return;
        }

        await TokenService.saveGoogleSession(token: jwt, email: userEmail);
        await NotificationService.syncFcmToken();
        if (!mounted) return;

        await Provider.of<ProfileViewModel>(context, listen: false).loadUserData();

        final firebaseUser = FirebaseAuth.instance.currentUser;
        if (firebaseUser != null) {
          Provider.of<NotificationViewModel>(context, listen: false).restartListening();
        }

        SnackbarUtils.showSuccess(context, "Welcome, ${user.displayName ?? 'User'}!");
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const BottomNavigationScreen()),
        );
      } else {
        _error("Google Sign In failed. Please try again.");
      }
    } catch (e) {
      debugPrint("Google Signup Exception: $e");
      if (mounted) _error("Google login failed. Please try again.");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
}