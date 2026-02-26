import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:spensr/function/esewa.dart';
import 'package:spensr/common/ui/custom_gradient_button.dart';
import 'package:spensr/screen/authentication/view/login_page.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/services/token_service.dart';
import 'package:provider/provider.dart';
import 'dart:convert';

class PremiumPage extends StatefulWidget {
  final String userEmail;
  const PremiumPage({super.key, required this.userEmail});

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  final PageController _pageController = PageController(viewportFraction: 0.85);
  int  _currentPage = 0;
  bool _isLoading   = false;

  static const String _baseUrl = 'http://10.0.2.2:5000/api';

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  final List<Map<String, dynamic>> plans = [
    {
      'title':        '7 Day Trial',
      'label':        'trial',
      'displayLabel': 'Trial',
      'price':        'Free',
      'priceValue':   '0',
      'subText':      'Try all premium features free for 7 days',
      'isFree':       true,
      'gradient':     [const Color(0xFF56CCF2), const Color(0xFF2F80ED)],
    },
    {
      'title':        '1 Month',
      'label':        'elite',
      'displayLabel': 'Elite',
      'price':        'Rs. 299',
      'priceValue':   '299',
      'subText':      'Perfect for individuals',
      'isFree':       false,
      'gradient':     [const Color(0xFFF4D35E), const Color(0xFFEE964B)],
    },
    {
      'title':        '3 Months',
      'label':        'royal',
      'displayLabel': 'Royal',
      'price':        'Rs. 799',
      'priceValue':   '799',
      'subText':      'Best value for enthusiasts',
      'isFree':       false,
      'gradient':     [const Color(0xFF8E9E5D), const Color(0xFF606C38)],
    },
    {
      'title':        'Unlimited',
      'label':        'unlimited',
      'displayLabel': 'Unlimited',
      'price':        'Rs. 1499',
      'priceValue':   '1499',
      'subText':      'One time payment, forever access',
      'isFree':       false,
      'gradient':     [const Color(0xFF7209B7), const Color(0xFF4361EE)],
    },
  ];

  // ── Get token ─────────────────────────────────────────────────────────────
  // FIX: Always prefer the stored JWT (set by both email login AND Google login
  // now that /api/auth/google returns an accessToken). Only fall back to a
  // fresh Firebase ID token if no JWT is stored — this prevents the mismatch
  // between Firebase's current user UID and the email stored in TokenService,
  // which was the root cause of all 401 "next is not a function" errors.
  Future<String?> _getToken() async {
    // 1. Prefer stored JWT — valid for email AND Google users after the server fix
    final jwt = await TokenService.getToken();
    if (jwt != null && jwt.isNotEmpty) {
      debugPrint('🔑 Using stored JWT');
      return jwt;
    }

    // 2. Fall back to fresh Firebase ID token (Google users who haven't
    //    re-logged since the server fix was deployed)
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      try {
        final token = await firebaseUser.getIdToken(true); // force refresh
        if (token != null && token.isNotEmpty) {
          debugPrint('🔑 Using fresh Firebase token (JWT not found)');
          return token;
        }
      } catch (e) {
        debugPrint('⚠️ Firebase token error: $e');
      }
    }

    // 3. Not logged in
    return null;
  }

  // ── Login gate ────────────────────────────────────────────────────────────
  Future<bool> _checkLogin() async {
    final token = await _getToken();
    if (token == null) {
      if (mounted) _showLoginRequiredDialog();
      return false;
    }
    return true;
  }

  // ── Entry point when user taps a plan card ────────────────────────────────
  Future<void> _onPlanSelected(Map<String, dynamic> plan) async {
    final loggedIn = await _checkLogin();
    if (!loggedIn) return;

    if (plan['isFree'] == true) {
      await _activateTrial();
    } else {
      if (mounted) _showActualPaymentSheet(plan);
    }
  }

  // ── FREE TRIAL ────────────────────────────────────────────────────────────
  Future<void> _activateTrial() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final token = await _getToken();
      if (token == null) { _showLoginRequiredDialog(); return; }

      debugPrint('🎁 Activating trial...');

      final response = await http.post(
        Uri.parse('$_baseUrl/payment/activate-trial'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200) {
        await context.read<ProfileViewModel>().refreshAfterPurchase();
        _showSuccessDialog(
          title: '🎉 Trial Started!',
          body:  'Your 7-day free trial is now active.\nEnjoy Spensr Premium!',
        );
      } else {
        final err = jsonDecode(response.body);
        _showSnackBar(err['message'] ?? 'Could not activate trial.');
      }
    } catch (e) {
      debugPrint('❌ Trial error: $e');
      if (mounted) _showSnackBar('Network error. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── PAID plan activation — called after eSewa SDK success ─────────────────
  // FIX: Uses _getToken() which now correctly prefers the stored JWT,
  // avoiding the Firebase UID / stored-email mismatch.
  Future<void> _activatePremium(String planLabel) async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final token = await _getToken();
      if (token == null) { _showLoginRequiredDialog(); return; }

      debugPrint('🚀 Activating $planLabel on backend...');

      final response = await http.post(
        Uri.parse('$_baseUrl/transactions/activate-premium'),
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'plan': planLabel}),
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      debugPrint('📡 Activation response ${response.statusCode}: ${response.body}');

      if (response.statusCode == 200) {
        await context.read<ProfileViewModel>().refreshAfterPurchase();
        _showSuccessDialog(
          title: '💎 Premium Active!',
          body:  'Your ${planLabel.toUpperCase()} plan is now active!',
        );
      } else {
        final err = jsonDecode(response.body);
        _showSnackBar(err['message'] ?? 'Activation failed. Please contact support.');
      }
    } catch (e) {
      debugPrint('❌ Activation error: $e');
      if (mounted) _showSnackBar('Network error. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showSuccessDialog({required String title, required String body}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161B30),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.green, size: 70),
            const SizedBox(height: 20),
            Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 25),
            CustomGradientButton(
  onPressed: () async {
    // 1. Refresh the user's plan and expiry info from your backend
    // This triggers the timer in your ProfileViewModel automatically
    await context.read<ProfileViewModel>().loadUserData();

    if (context.mounted) {
      // 2. Close the Success Dialog
      Navigator.pop(ctx); 
      // 3. Go back from PremiumPage to the Profile/Account screen
      Navigator.pop(context);
    }
  },
  buttonLabel: 'Awesome!',
  borderRadius: 20,
),
          ],
        ),
      ),
    );
  }

  void _showLoginRequiredDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161B30),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Login Required', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Please log in to access premium plans.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(context,
                MaterialPageRoute(builder: (_) => const LoginPage()));
            },
            child: const Text('Login', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showActualPaymentSheet(Map<String, dynamic> plan) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161B30),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Payment Method',
              style: TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            ListTile(
              leading: Image.network(
                'https://esewa.com.np/common/images/esewa_logo.png',
                width: 40,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.payment, color: Colors.green, size: 40),
              ),
              title: const Text('eSewa', style: TextStyle(color: Colors.white)),
              trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
              onTap: () async {
                Navigator.pop(sheetCtx);
                if (!mounted) return;
                setState(() => _isLoading = true);
                try {
                  await Esewa().pay(
                    productId:       'PAY_${DateTime.now().millisecondsSinceEpoch}',
                    productName:     plan['displayLabel'],
                    productPrice:    plan['priceValue'],
                    email:           widget.userEmail,
                    planName:        plan['label'],
                    onVerifySuccess: () => _activatePremium(plan['label']),
                  );
                } catch (e) {
                  debugPrint('eSewa SDK Error: $e');
                } finally {
                  if (mounted) setState(() => _isLoading = false);
                }
              },
            ),
            const Divider(color: Colors.white10),
          ],
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0E1B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              const Text('Pricing Plans',
                style: TextStyle(
                  color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Flexible Plans for Everyone',
                style: TextStyle(color: Colors.white54, fontSize: 14)),
              const SizedBox(height: 16),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemCount: plans.length,
                  itemBuilder: (_, i) => _buildPlanCard(plans[i], i == _currentPage),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.cyan)),
            ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(Map<String, dynamic> plan, bool isSelected) {
    final isFree = plan['isFree'] == true;
    return AnimatedScale(
      scale: isSelected ? 1.0 : 0.9,
      duration: const Duration(milliseconds: 300),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF161B30),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isSelected ? Colors.blue.withOpacity(0.5) : Colors.white10),
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(plan['title'],
                    style: const TextStyle(
                      color: Colors.amber, fontSize: 22, fontWeight: FontWeight.bold)),
                  if (isFree) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.green.withOpacity(0.6)),
                      ),
                      child: const Text('FREE',
                        style: TextStyle(
                          color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: plan['gradient'],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(
                    color: (plan['gradient'][0] as Color).withOpacity(0.3),
                    blurRadius: 15, offset: const Offset(0, 8),
                  )],
                ),
                child: Column(children: [
                  Text(plan['displayLabel'],
                    style: const TextStyle(
                      color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Text(plan['price'],
                    style: const TextStyle(
                      color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                ]),
              ),
              const SizedBox(height: 20),
              Text(plan['subText'],
                style: const TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 20),
              CustomGradientButton(
                onPressed: () => _onPlanSelected(plan),
                buttonLabel: isFree ? 'Start Free Trial' : 'Get started!',
                borderRadius: 25,
              ),
              const SizedBox(height: 24),
              _buildFeature('Unlimited transaction tracking'),
              _buildFeature('Smart budget insights'),
              _buildFeature('Sync across devices'),
              if (isFree) _buildFeature('No credit card required'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeature(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        const Icon(Icons.check_circle_outline, color: Colors.cyan, size: 18),
        const SizedBox(width: 12),
        Expanded(child: Text(text,
          style: const TextStyle(color: Colors.white, fontSize: 13))),
      ]),
    );
  }
}