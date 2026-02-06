import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:spensr/function/esewa.dart';
import 'package:spensr/common/ui/custom_gradient_button.dart';
import 'package:spensr/screen/authentication/view/login_page.dart';

class PremiumPage extends StatefulWidget {
  final String userEmail;

  const PremiumPage({super.key, required this.userEmail});

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  final PageController _pageController = PageController(viewportFraction: 0.85);
  int _currentPage = 0;
  bool _isLoading = false;

  // Local variable to store the email so we can update it after login
  late String _activeEmail;

  @override
  void initState() {
    super.initState();
    _activeEmail = widget.userEmail;
  }

  final List<Map<String, dynamic>> plans = [
    {
      'title': '1 Month',
      'label': 'Standard',
      'price': '\$29.99',
      'priceValue': '29.99',
      'subText': 'Perfect for Single person',
      'gradient': [const Color(0xFF8E9E5D), const Color(0xFF606C38)],
    },
    {
      'title': '3 Months',
      'label': 'Elite',
      'price': '\$59.99',
      'priceValue': '59.99',
      'subText': 'Perfect for Single person',
      'gradient': [const Color(0xFFF4D35E), const Color(0xFFEE964B)],
    },
    {
      'title': 'Unlimited',
      'label': 'Royal',
      'price': '\$99.99',
      'priceValue': '99.99',
      'subText': 'Get Premium With No Recurring Fees',
      'gradient': [const Color(0xFF7209B7), const Color(0xFF4361EE)],
    },
  ];

  Future<void> _activatePremium(BuildContext context, String planLabel) async {
    if (_activeEmail.isEmpty) {
      debugPrint("❌ ERROR: _activeEmail is EMPTY!");
      return;
    }

    setState(() => _isLoading = true);

    try {
      debugPrint("Sending activation request for: $_activeEmail");
      
      final response = await http.post(
        Uri.parse("http://10.0.2.2:5000/api/transactions/activate-premium"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": _activeEmail.trim(),
          "plan": planLabel,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        if (mounted) _showSuccessDialog(context);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Activation Failed: ${response.body}")),
          );
        }
      }
    } catch (e) {
      debugPrint("Network Error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSuccessDialog(BuildContext context) {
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
            const Text("Payment Successful!",
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text("Your premium account is now active.",
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 25),
            CustomGradientButton(
              onPressed: () {
                Navigator.pop(ctx); // Close Dialog
                Navigator.pop(context); // Close Premium Page
              },
              buttonLabel: 'Awesome!',
              borderRadius: 20,
            )
          ],
        ),
      ),
    );
  }

  Future<void> _showPaymentOptions(BuildContext parentContext, Map<String, dynamic> plan) async {
    // 1. GATEKEEPER: If no email, send to login and WAIT for result
    if (_activeEmail.isEmpty) {
      ScaffoldMessenger.of(parentContext).showSnackBar(
        const SnackBar(content: Text("Login required to continue.")),
      );

      // IMPORTANT: Pass isFromPremium: true so LoginPage knows to pop back here
      final result = await Navigator.push(
        parentContext,
        MaterialPageRoute(
          builder: (context) => const LoginPage(isFromPremium: true),
        ),
      );

      // 2. If login succeeded (result contains email), update state and re-open this sheet
      if (result != null && result is String && result.isNotEmpty) {
        setState(() {
          _activeEmail = result;
        });
        
        if (!mounted) return;
        // Re-trigger the payment options automatically now that we have an email
        _showPaymentOptions(parentContext, plan); 
      }
      return; // Stop execution here if we had to go to login
    }

    // 3. If logged in, show the payment method selection
    showModalBottomSheet(
      context: parentContext,
      backgroundColor: const Color(0xFF161B30),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Payment Method',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              ListTile(
                leading: Image.network('https://esewa.com.np/common/images/esewa_logo.png', width: 40),
                title: const Text('eSewa', style: TextStyle(color: Colors.white)),
                trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
                onTap: () async {
                  Navigator.pop(context); // Close bottom sheet
                  setState(() => _isLoading = true);

                  try {
                    await Esewa().pay(
                      productId: 'PAY_${DateTime.now().millisecondsSinceEpoch}',
                      productName: '${plan['label']} Plan',
                      productPrice: plan['priceValue'],
                      onVerifySuccess: () => _activatePremium(parentContext, plan['label']),
                    );
                  } catch (e) {
                    debugPrint("eSewa SDK Error: $e");
                  } finally {
                    // Small delay to ensure state updates smoothly
                    Future.delayed(const Duration(milliseconds: 500), () {
                      if (mounted) setState(() => _isLoading = false);
                    });
                  }
                },
              ),
              const Divider(color: Colors.white10),
            ],
          ),
        );
      },
    );
  }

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
                  style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Flexible Plans for Everyone',
                  style: TextStyle(color: Colors.white54, fontSize: 14)),
              const SizedBox(height: 16),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) => setState(() => _currentPage = index),
                  itemCount: plans.length,
                  itemBuilder: (context, index) => _buildPlanCard(plans[index], index == _currentPage),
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

  Widget _buildPlanCard(Map<String, dynamic> plan, bool isSelected) {
    return AnimatedScale(
      scale: isSelected ? 1.0 : 0.9,
      duration: const Duration(milliseconds: 300),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF161B30),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: isSelected ? Colors.blue.withOpacity(0.5) : Colors.white10),
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Text(plan['title'],
                  style: const TextStyle(color: Colors.amber, fontSize: 22, fontWeight: FontWeight.bold)),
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
                      )
                    ]),
                child: Column(
                  children: [
                    Text(plan['label'],
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    Text('${plan['price']}',
                        style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(plan['subText'], style: const TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 20),
              CustomGradientButton(
                onPressed: () => _showPaymentOptions(context, plan),
                buttonLabel: 'Get started!',
                borderRadius: 25,
              ),
              const SizedBox(height: 24),
              _buildFeature('Unlimited transaction tracking'),
              _buildFeature('Smart budget insights'),
              _buildFeature('Sync across devices'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeature(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: Colors.cyan, size: 18),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13))),
        ],
      ),
    );
  }
}