import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/common/services/auth_method.dart';
import 'package:spensr/screen/authentication/view/forget_password_page.dart';
import 'package:spensr/screen/authentication/view/signup_page.dart';
import 'package:spensr/screen/bottom_navigation_screen.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/services/auth_service.dart';
import 'package:spensr/services/biometric_service.dart';
import 'package:spensr/services/notification_service.dart';
import 'package:spensr/services/token_service.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/common/utils/my_snackbar.dart';
import 'package:spensr/screen/profile/viewmodel/notification_viewmodel.dart';

class LoginPage extends StatefulWidget {
  final bool isFromPremium;
  const LoginPage({super.key, this.isFromPremium = false});

  @override
  State<LoginPage> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();

  bool loading = false;
  bool _obscurePassword = true;
  bool _biometricAvailable = false;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final _biometricService = BiometricService();

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // ─── Biometric Setup ────────────────────────────────────────────────────────

  Future<void> _checkBiometric() async {
    final available = await _biometricService.isAvailable();
    final enabled = await TokenService.isBiometricEnabled();
    final savedToken = await TokenService.getBiometricToken();
    debugPrint(
      '[BIO] available=$available enabled=$enabled savedToken=${savedToken != null}',
    );
    if (mounted) {
      setState(
        () => _biometricAvailable = available && enabled && savedToken != null,
      );
    }
    debugPrint('[BIO] _biometricAvailable=$_biometricAvailable');
    if (_biometricAvailable) _triggerBiometric();
  }

  Future<void> _triggerBiometric() async {
    debugPrint('[BIO] Triggering biometric authentication...');
    final authenticated = await _biometricService.authenticate();
    debugPrint('[BIO] authenticated=$authenticated');
    if (!authenticated || !mounted) return;

    final savedToken = await TokenService.getBiometricToken();
    final savedEmail = await TokenService.getBiometricEmail();

    if (savedToken == null || savedEmail == null) {
      debugPrint('[BIO] No saved biometric session found');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please login manually first to set up biometrics'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    await TokenService.save(savedToken);
    await TokenService.saveUserEmail(savedEmail);
    await NotificationService.syncFcmToken();
    if (!mounted) return;

    await Provider.of<ProfileViewModel>(context, listen: false).loadUserData();

   
    Provider.of<NotificationViewModel>(context, listen: false).restartListening();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const BottomNavigationScreen()),
      (route) => false,
    );
  }

  // ─── Validators ─────────────────────────────────────────────────────────────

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

  // ─── Email/Password Login ───────────────────────────────────────────────────

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      final res = await AuthService().login(
        emailController.text.trim(),
        passwordController.text.trim(),
      );

      final int statusCode = res["status"];
      final dynamic responseData = res["data"];

      switch (statusCode) {
        case 200:
        case 201:
          if (responseData != null && responseData["data"] != null) {
            final token = responseData["data"]["accessToken"];
            final userEmail = emailController.text.trim();
            final password = passwordController.text.trim();

            // Step 1: Save JWT and email to local storage
            await TokenService.save(token);
            await TokenService.saveUserEmail(userEmail);

            // Step 2: Sync FCM token to backend for push notifications
            await NotificationService.syncFcmToken();

            // Step 3: Offer biometric setup if available and not already enabled
            final available = await _biometricService.isAvailable();
            debugPrint('[BIO] Post-login biometric available=$available');
            if (available && mounted) {
              final alreadyEnabled = await TokenService.isBiometricEnabled();
              if (!alreadyEnabled) {
                final enable = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: Colors.black87,
                    title: const Text(
                      "Enable Biometrics",
                      style: TextStyle(color: Colors.white),
                    ),
                    content: const Text(
                      "Would you like to use fingerprint or face ID to login next time?",
                      style: TextStyle(color: Colors.white70),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text("No"),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text("Yes"),
                      ),
                    ],
                  ),
                );
                if (enable == true) {
                  await TokenService.setBiometricEnabled(true);
                  await TokenService.saveBiometricSession(token, userEmail);
                }
              } else {
                await TokenService.saveBiometricSession(token, userEmail);
              }
            }

            // Step 4: Sync Firebase Auth for Firestore access
            // Non-critical — if this fails, the app still works
            try {
              await FirebaseAuth.instance.signInWithEmailAndPassword(
                email: userEmail,
                password: password,
              );
            } catch (firebaseError) {
              debugPrint("Firebase Sync Failed (non-critical): $firebaseError");
            }

            if (mounted) {
              // Step 5: Load profile data from backend
              await Provider.of<ProfileViewModel>(
                context,
                listen: false,
              ).loadUserData();

              // Step 6: Start Firestore notifications listener.
              // ✅ Safe here because the email/password user already has a
              // Firestore doc created during signup (upsertFirestoreUser in signup controller)
              Provider.of<NotificationViewModel>(
                context,
                listen: false,
              ).restartListening();

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const BottomNavigationScreen(),
                ),
                (route) => false,
              );

              // Step 7: FCM token sync — fire and forget, non-critical
              GoogleSignInService.updateTokenOnBackend(
                userEmail,
              ).catchError((e) => debugPrint("FCM sync error: $e"));
            }
          } else {
            _showError("Server error: Missing session data.");
          }
          break;
        case 401:
          _showError("Incorrect password.");
          passwordController.clear();
          break;
        case 404:
          _showError("No account found.");
          break;
        default:
          _showError("Login failed ($statusCode)");
      }
    } catch (e) {
      debugPrint("Login Exception: $e");
      _showError("Something went wrong.");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  // ─── Google Sign-In ─────────────────────────────────────────────────────────

  Future<void> _signInWithGoogle() async {
    if (loading) return;
    setState(() => loading = true);
    try {
      // Step 1: Trigger Google OAuth — gets Firebase UserCredential
    
      final userCredential = await GoogleSignInService.signInWithGoogle();
      if (userCredential == null || !mounted) return;

      final user = userCredential.user;
      if (user == null) return;

      final userEmail = user.email;
      if (userEmail == null) return;

      // Step 2: Get a fresh Firebase ID token to send to our backend
      final firebaseIdToken = await user.getIdToken(true);
      debugPrint('🔑 Got Firebase ID token, sending to server...');

      // Step 3: Send the token to our backend.
     
      final res = await AuthService().googleSignIn(firebaseIdToken!);
      debugPrint('🔍 FULL SERVER RESPONSE: ${res.toString()}');

      if (res["status"] == 200) {
        final jwt = res["data"]["data"]["accessToken"];
        if (jwt == null) {
          _showError("Server did not return a token.");
          return;
        }

        // Step 4: Save JWT and Google session to local storage
        await TokenService.saveGoogleSession(token: jwt, email: userEmail);
        debugPrint('✅ JWT saved: ${jwt.substring(0, 20)}...');

        // Step 5: Sync FCM token to backend
        await NotificationService.syncFcmToken();
        if (!mounted) return;

        // Step 6: Load profile from backend
        await Provider.of<ProfileViewModel>(
          context,
          listen: false,
        ).loadUserData();

       
        Provider.of<NotificationViewModel>(
          context,
          listen: false,
        ).restartListening();

        // Step 8: Navigate to home
        if (widget.isFromPremium) {
          Navigator.pop(context, userEmail);
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const BottomNavigationScreen()),
            (route) => false,
          );
        }

        // Step 9: FCM token sync — fire and forget, non-critical
        GoogleSignInService.updateTokenOnBackend(userEmail).catchError((e) {
          debugPrint("Non-critical FCM sync error: $e");
        });
      } else {
        debugPrint('❌ Server rejected token: ${res["data"]}');
        _showError("Google Sign In failed. Please try again.");
      }
    } catch (e) {
      debugPrint("Google Sign In Exception: $e");
      
      if (e.toString().contains('unavailable') ||
          e.toString().contains('UNAVAILABLE')) {
        _showError("Connection issue. Please check your internet and try again.");
      } else {
        _showError("Google login failed. Please try again.");
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────

  void _showError(String msg) {
    if (!mounted) return;
    SnackbarUtils.showError(context, msg);
  }

  // ─── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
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
                      ),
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

                      inputField(
                        "Email Address",
                        emailController,
                        colors,
                        validator: _validateEmail,
                      ),
                      const SizedBox(height: 16),

                      inputField(
                        "Password",
                        passwordController,
                        colors,
                        obscure: _obscurePassword,
                        isPassword: true,
                        validator: _validatePassword,
                        onToggleEye: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ForgotPasswordPage(),
                              ),
                            ),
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
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: loading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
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

                      if (_biometricAvailable) ...[
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: _triggerBiometric,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.fingerprint,
                                  color: Colors.white,
                                  size: 22,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  "Login with Biometrics",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 26),
                      const Row(
                        children: [
                          Expanded(child: Divider(color: Colors.white24)),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              "Or Signup with",
                              style: TextStyle(color: Colors.white54),
                            ),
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
                        ],
                      ),

                      const SizedBox(height: 26),
                      Center(
                        child: GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SignupPage(),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                "Don't have an account?",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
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
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Reusable Widgets ────────────────────────────────────────────────────────

  Widget inputField(
    String label,
    TextEditingController controller,
    AppColors colors, {
    bool obscure = false,
    bool isPassword = false,
    VoidCallback? onToggleEye,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          validator: validator,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.black54,
            hintText: "Enter $label",
            hintStyle: const TextStyle(color: Colors.white38),
            errorStyle: const TextStyle(color: Colors.redAccent),
            suffixIcon: isPassword
                ? IconButton(
                    icon: Icon(
                      obscure ? Icons.visibility_off : Icons.visibility,
                      color: Colors.white38,
                    ),
                    onPressed: onToggleEye,
                  )
                : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.white10),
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
        decoration: BoxDecoration(shape: BoxShape.circle, color: colors.tileBG),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }
}