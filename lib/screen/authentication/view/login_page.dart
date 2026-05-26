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
import 'package:spensr/common/ui/auth_page_layout.dart';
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

  final emailController    = TextEditingController();
  final passwordController = TextEditingController();
  final _biometricService  = BiometricService();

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

  // ─── Helper: start notifications safely ────────────────────────────────────
  // Checks that FirebaseAuth has a current user before starting the listener.
  // This is the root fix — free users were silently failing Firebase sign-in,
  // leaving currentUser null so the Firestore listener never started.
  void _startNotificationsIfAuthed() {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      debugPrint('✅ Firebase user confirmed (${firebaseUser.uid}) — starting notification listener');
      Provider.of<NotificationViewModel>(context, listen: false).restartListening();
    } else {
      debugPrint('⚠️ Firebase currentUser is null — notification listener NOT started. '
          'Ensure all users have a Firebase Auth account created during signup.');
    }
  }

  // ─── Biometric Setup ────────────────────────────────────────────────────────

  Future<void> _checkBiometric() async {
    final available  = await _biometricService.isAvailable();
    final enabled    = await TokenService.isBiometricEnabled();
    final savedToken = await TokenService.getBiometricToken();
    debugPrint(
      '[BIO] available=$available enabled=$enabled savedToken=${savedToken != null}',
    );
    if (mounted) {
      setState(() => _biometricAvailable = available && enabled && savedToken != null);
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

    // ✅ Safe: biometric re-login means Firebase was already authed before,
    // so currentUser should still be valid.
    _startNotificationsIfAuthed();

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

      final int    statusCode   = res["status"];
      final dynamic responseData = res["data"];

      switch (statusCode) {
        case 200:
        case 201:
          if (responseData != null && responseData["data"] != null) {
            final token     = responseData["data"]["accessToken"];
            final userEmail = emailController.text.trim();
            final password  = passwordController.text.trim();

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

            // Step 4: Sync Firebase Auth so Firestore reads work for ALL users.
            // ⚠️  FIX: This was silently failing for free users whose Firebase
            // Auth account didn't exist, leaving currentUser == null and causing
            // the notification listener to never start.
            // Now we log the outcome clearly and guard the listener call below.
            try {
              await FirebaseAuth.instance.signInWithEmailAndPassword(
                email: userEmail,
                password: password,
              );
              debugPrint('✅ Firebase Auth synced for uid: ${FirebaseAuth.instance.currentUser?.uid}');
            } catch (firebaseError) {
              // This will fail if the user has no Firebase account.
              // Ensure signup calls FirebaseAuth.createUserWithEmailAndPassword
              // for every user so this sync always succeeds.
              debugPrint('❌ Firebase Auth sync failed (notifications will not work): $firebaseError');
            }

            if (mounted) {
              // Step 5: Load profile data from backend
              await Provider.of<ProfileViewModel>(
                context,
                listen: false,
              ).loadUserData();

              // Step 6: Start Firestore notification listener ONLY if Firebase
              // Auth succeeded. This fixes the bug where free users had no
              // Firebase account → currentUser was null → _col returned null
              // → listener silently never started.
              _startNotificationsIfAuthed();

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
      // Step 1: Trigger Google OAuth — gets Firebase UserCredential.
      // Google sign-in already sets FirebaseAuth.currentUser automatically,
      // so no separate signInWithEmailAndPassword is needed here.
      final userCredential = await GoogleSignInService.signInWithGoogle();
      if (userCredential == null || !mounted) return;

      final user = userCredential.user;
      if (user == null) return;

      final userEmail = user.email;
      if (userEmail == null) return;

      // Step 2: Get a fresh Firebase ID token to send to our backend
      final firebaseIdToken = await user.getIdToken(true);
      debugPrint('🔑 Got Firebase ID token, sending to server...');

      // Step 3: Send the token to our backend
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

        // Step 7: Start notification listener — Google sign-in already set
        // FirebaseAuth.currentUser so this is always safe for Google users.
        _startNotificationsIfAuthed();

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

    return AuthPageLayout(
      title: 'Login',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AuthTextField(
              label: 'Email Address',
              controller: emailController,
              validator: _validateEmail,
            ),
            const SizedBox(height: 16),
            AuthTextField(
              label: 'Password',
              controller: passwordController,
              obscure: _obscurePassword,
              isPassword: true,
              validator: _validatePassword,
              onToggleEye: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ForgotPasswordPage(),
                  ),
                ),
                child: Text(
                  'Forgot Password?',
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            AuthPrimaryButton(
              label: 'Login',
              loading: loading,
              onPressed: _handleLogin,
            ),
            if (_biometricAvailable) ...[
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _triggerBiometric,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: colors.tileBG,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.divider),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.fingerprint, color: colors.primaryText, size: 22),
                      const SizedBox(width: 10),
                      Text(
                        'Login with Biometrics',
                        style: TextStyle(color: colors.primaryText, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 26),
            Row(
              children: [
                Expanded(child: Divider(color: colors.divider)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('Or Sign in with', style: TextStyle(color: colors.subtitleText)),
                ),
                Expanded(child: Divider(color: colors.divider)),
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
                  MaterialPageRoute(builder: (_) => const SignupPage()),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account?",
                      style: TextStyle(color: colors.subtitleText, fontSize: 14),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Signup',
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
        child: Icon(icon, color: colors.primaryText, size: 30),
      ),
    );
  }
}