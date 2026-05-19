import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:spensr/config/api_config.dart';
import 'package:spensr/function/esewa.dart';
import 'package:spensr/common/ui/custom_gradient_button.dart';
import 'package:spensr/screen/authentication/view/login_page.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/services/token_service.dart';
import 'package:spensr/theme/app_theme_manager.dart';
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

  static final String _baseUrl = '${ApiConfig.baseUrl}/api';

  final List<Map<String, dynamic>> plans = [
    {
      'title':        '7 Day Trial',
      'label':        'trial',
      'displayLabel': 'Trial',
      'price':        'Free',
      'priceValue':   '0',
      'subText':      'Try all premium features free for 7 days',
      'features': {
        'ai': true, 'unlimitedVoice': true, 'alerts': true, 'analytics': true, 'export': true, 'budget': true,
      },
      'isFree': true,
      'gradient': [const Color(0xFF56CCF2), const Color(0xFF2F80ED)],
    },
    {
      'title':        'Elite',
      'label':        'monthly',
      'displayLabel': '1 Month',
      'price':        'Rs. 299',
      'priceValue':   '299',
      'subText':      'Perfect for individuals',
      'features': {
        'ai': true, 'unlimitedVoice': true, 'alerts': true, 'analytics': false, 'export': false, 'budget': false,
      },
      'isFree': false,
      'gradient': [const Color(0xFFF4D35E), const Color(0xFFEE964B)],
    },
    {
      'title':        'Royal',
      'label':        'quarterly',
      'displayLabel': '3 Months',
      'price':        'Rs. 799',
      'priceValue':   '799',
      'subText':      'Best value for enthusiasts',
      'features': {
        'ai': true, 'unlimitedVoice': true, 'alerts': true, 'analytics': true, 'export': false, 'budget': false,
      },
      'isFree': false,
      'gradient': [const Color(0xFF8E9E5D), const Color(0xFF606C38)],
    },
    {
      'title':        'Unlimited',
      'label':        'lifetime',
      'displayLabel': 'Unlimited',
      'price':        'Rs. 1499',
      'priceValue':   '1499',
      'subText':      'One time payment, forever access',
      'features': {
        'ai': true, 'unlimitedVoice': true, 'alerts': true, 'analytics': true, 'export': true, 'budget': true,
      },
      'isFree': false,
      'gradient': [const Color(0xFF7209B7), const Color(0xFF4361EE)],
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<String?> _getToken() async {
    final jwt = await TokenService.getToken();
    if (jwt != null && jwt.isNotEmpty) return jwt;
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      try {
        final token = await firebaseUser.getIdToken(true);
        if (token != null && token.isNotEmpty) return token;
      } catch (e) {
        debugPrint('⚠️ Firebase token error: $e');
      }
    }
    return null;
  }

  Future<bool> _checkLogin() async {
    final token = await _getToken();
    if (token == null) {
      if (mounted) _showLoginRequiredDialog();
      return false;
    }
    return true;
  }

  Future<void> _onPlanSelected(Map<String, dynamic> plan) async {
    final loggedIn = await _checkLogin();
    if (!loggedIn) return;

    final vm        = context.read<ProfileViewModel>();
    final isTrial   = plan['isFree'] == true;
    final planKey   = vm.planKey;
    final isExpired = vm.timeLeft == 'Expired' || !vm.isPremium;

    final hasActivePaidPlan =
      vm.isPremium &&
      planKey != 'free' &&
      planKey != 'none' &&
      planKey != 'trial' &&
      !isExpired;

    if (hasActivePaidPlan) {
      _showBlockedDialog(planKey, vm.timeLeft);
      return;
    }

    if (isTrial && vm.isPremium && planKey == 'trial' && !isExpired) {
      _showSnackBar('You already have an active trial.');
      return;
    }

    if (isTrial) {
      await _activateTrial();
    } else {
      if (mounted) _showActualPaymentSheet(plan);
    }
  }

  Future<void> _activateTrial() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final token = await _getToken();
      if (token == null) { _showLoginRequiredDialog(); return; }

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
        final body    = jsonDecode(response.body);
        final message = body['message'] ?? '';
        _showSnackBar(message.isNotEmpty ? message : 'Could not activate trial.');
      }
    } catch (e) {
      debugPrint('❌ Trial error: $e');
      if (mounted) _showSnackBar('Network error. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showBlockedDialog(String currentPlan, String timeLeft) {
    final isDark    = context.read<AppThemeManager>().isDark;
    final bgColor   = isDark ? const Color(0xFF161B30) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1A1D23);
    final subColor  = isDark ? Colors.white70 : Colors.black54;

    const planNames = {
      'monthly':   'Elite',
      'quarterly': 'Royal',
      'lifetime':  'Unlimited',
      'trial':     '7-Day Trial',
    };
    final displayName = planNames[currentPlan] ?? currentPlan.toUpperCase();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_clock, color: Colors.orangeAccent, size: 60),
            const SizedBox(height: 16),
            Text(
              'Plan Already Active',
              textAlign: TextAlign.center,
              style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              'You\'re currently on the $displayName plan ($timeLeft).\n\nYou can switch plans once your current plan expires.',
              textAlign: TextAlign.center,
              style: TextStyle(color: subColor, fontSize: 13),
            ),
            const SizedBox(height: 24),
            CustomGradientButton(
              onPressed: () => Navigator.pop(ctx),
              buttonLabel: 'Got it',
              borderRadius: 20,
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccessDialog({required String title, required String body}) {
    final isDark    = context.read<AppThemeManager>().isDark;
    final bgColor   = isDark ? const Color(0xFF161B30) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1A1D23);
    final subColor  = isDark ? Colors.white70 : Colors.black54;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.green, size: 70),
            const SizedBox(height: 20),
            Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(body,
              textAlign: TextAlign.center,
              style: TextStyle(color: subColor)),
            const SizedBox(height: 25),
            CustomGradientButton(
              onPressed: () async {
                await context.read<ProfileViewModel>().loadUserData();
                if (context.mounted) {
                  Navigator.pop(ctx);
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
    final isDark    = context.read<AppThemeManager>().isDark;
    final bgColor   = isDark ? const Color(0xFF161B30) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1A1D23);
    final subColor  = isDark ? Colors.white70 : Colors.black54;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Login Required', style: TextStyle(color: textColor)),
        content: Text('Please log in to access premium plans.', style: TextStyle(color: subColor)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: isDark ? Colors.white38 : Colors.black38)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginPage()));
            },
            child: const Text('Login', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showActualPaymentSheet(Map<String, dynamic> plan) {
    final isDark    = context.read<AppThemeManager>().isDark;
    final sheetBG   = isDark ? const Color(0xFF161B30) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1A1D23);
    final divColor  = isDark ? Colors.white10 : Colors.black12;

    showModalBottomSheet(
      context: context,
      backgroundColor: sheetBG,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Payment Method',
              style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Image.network(
                'https://esewa.com.np/common/images/esewa_logo.png',
                width: 40,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.payment, color: Colors.green, size: 40),
              ),
              title: Text('eSewa', style: TextStyle(color: textColor)),
              trailing: Icon(
                Icons.arrow_forward_ios,
                color: isDark ? Colors.white24 : Colors.black26,
                size: 16,
              ),
              onTap: () async {
                Navigator.pop(sheetCtx);
                if (!mounted) return;
                setState(() => _isLoading = true);
                try {
                  await Esewa().pay(
                    productId:    'PAY_${DateTime.now().millisecondsSinceEpoch}',
                    productName:  plan['displayLabel'],
                    productPrice: plan['priceValue'],
                    email:        widget.userEmail,
                    planName:     plan['label'],
                    onVerifySuccess: () async {
                      if (mounted) {
                        await context.read<ProfileViewModel>().refreshAfterPurchase();
                        _showSuccessDialog(
                          title: '💎 Premium Active!',
                          body:  'Your ${plan['title']} plan is now active!',
                        );
                      }
                    },
                  );
                } catch (e) {
                  debugPrint('eSewa SDK Error: $e');
                } finally {
                  if (mounted) setState(() => _isLoading = false);
                }
              },
            ),
            Divider(color: divColor),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isDark     = context.watch<AppThemeManager>().isDark;
    final bgColor    = isDark ? const Color(0xFF0B0E1B) : const Color(0xFFF0F4FF);
    final titleColor = isDark ? Colors.white : const Color(0xFF1A1D23);
    final subColor   = isDark ? Colors.white54 : Colors.black45;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: titleColor),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Text('Pricing Plans',
                style: TextStyle(color: titleColor, fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Flexible Plans for Everyone',
                style: TextStyle(color: subColor, fontSize: 14)),
              const SizedBox(height: 16),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemCount: plans.length,
                  itemBuilder: (_, i) => _buildPlanCard(plans[i], i == _currentPage, isDark),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(child: CircularProgressIndicator(color: Colors.cyan)),
            ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(Map<String, dynamic> plan, bool isSelected, bool isDark) {
    final isFree    = plan['isFree'] == true;
    final cardBG    = isDark ? const Color(0xFF161B30) : Colors.white;
    final border    = isSelected
        ? Colors.blue.withOpacity(0.5)
        : (isDark ? Colors.white10 : Colors.black12);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1D23);
    final subColor  = isDark ? Colors.white70 : Colors.black54;

    final vm        = context.watch<ProfileViewModel>();
    final isExpired = vm.timeLeft == 'Expired' || !vm.isPremium;
    final isOnTrial = vm.isPremium && vm.planKey == 'trial' && !isExpired;

    String buttonLabel;
    if (isFree) {
      buttonLabel = isOnTrial ? 'Trial Active' : 'Start Free Trial';
    } else {
      buttonLabel = isOnTrial ? 'Upgrade Now' : 'Get Started';
    }

    return AnimatedScale(
      scale: isSelected ? 1.0 : 0.9,
      duration: const Duration(milliseconds: 300),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: cardBG,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: border),
          boxShadow: isDark
              ? []
              : [const BoxShadow(color: Colors.black12, blurRadius: 12, offset: Offset(0, 4))],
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
                        style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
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
                  boxShadow: [
                    BoxShadow(
                      color: (plan['gradient'][0] as Color).withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(children: [
                  Text(plan['displayLabel'],
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Text(plan['price'],
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                ]),
              ),
              const SizedBox(height: 20),
              Text(plan['subText'], style: TextStyle(color: subColor, fontSize: 14)),
              const SizedBox(height: 20),
              CustomGradientButton(
                onPressed: () => _onPlanSelected(plan),
                buttonLabel: buttonLabel,
                borderRadius: 25,
              ),
              const SizedBox(height: 24),
              _buildFeatureWithFlag('AI features',         plan['features']?['ai']             ?? false, textColor),
              _buildFeatureWithFlag('Unlimited voice',     plan['features']?['unlimitedVoice'] ?? false, textColor),
              _buildFeatureWithFlag('Alerts',              plan['features']?['alerts']          ?? false, textColor),
              _buildFeatureWithFlag('Analytics & reports', plan['features']?['analytics']       ?? false, textColor),
              _buildFeatureWithFlag('Budget & Threshold',  plan['features']?['budget']          ?? false, textColor),
              _buildFeatureWithFlag('Export (CSV/Excel)',  plan['features']?['export']          ?? false, textColor),
              if (isFree) _buildFeature('No credit card required', textColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeature(String text, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        const Icon(Icons.check_circle_outline, color: Colors.cyan, size: 18),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: TextStyle(color: textColor, fontSize: 13))),
      ]),
    );
  }

  Widget _buildFeatureWithFlag(String text, bool enabled, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Icon(enabled ? Icons.check_circle : Icons.lock,
          color: enabled ? Colors.cyan : Colors.grey, size: 18),
        const SizedBox(width: 12),
        Expanded(child: Text(text,
          style: TextStyle(color: enabled ? textColor : Colors.grey, fontSize: 13))),
      ]),
    );
  }
}