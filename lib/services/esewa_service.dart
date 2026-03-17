import 'package:dio/dio.dart';
import 'package:esewa_flutter_sdk/esewa_flutter_sdk.dart';
import 'package:esewa_flutter_sdk/esewa_config.dart';
import 'package:esewa_flutter_sdk/esewa_payment.dart';
import 'package:esewa_flutter_sdk/esewa_payment_success_result.dart';
import 'package:flutter/material.dart';
import 'package:spensr/config/api_config.dart';
import 'package:spensr/constant/esewa.dart';
import 'package:spensr/services/notification_service.dart';
import 'package:spensr/services/auth_service.dart'; // your existing auth service

// Base URL — swap 10.0.2.2 for your real server when deploying
final String _baseUrl = '${ApiConfig.baseUrl}/api';

class EsewaService {
  final Dio _dio = Dio();

  // ── Plan display config (matches backend PLAN_CONFIG keys) ─────────────────
  static const Map<String, Map<String, dynamic>> planConfig = {
    'trial':     {'label': '7-Day Trial',  'price': 0,    'days': 7   },
    'elite':     {'label': 'Elite',        'price': 299,  'days': 30  },
    'royal':     {'label': 'Royal',        'price': 799,  'days': 90  },
    'unlimited': {'label': 'Unlimited',    'price': 1499, 'days': null},
  };

  // ── Get auth token from wherever you store it (SharedPreferences, etc.) ────
  Future<String?> _getToken() async {
    return await AuthService.getToken(); // returns null if not logged in
  }

  // ── Dio options with auth header ───────────────────────────────────────────
  Future<Options> _authOptions() async {
    final token = await _getToken();
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  // ─── Main entry point ──────────────────────────────────────────────────────
  // Call this when user taps a "Buy" button on the pricing screen.
  // planKey: 'trial' | 'elite' | 'royal' | 'unlimited'

  Future<void> pay({
    required BuildContext context,
    required String planKey,
    required VoidCallback onSuccess, // called after plan is activated on backend
  }) async {
    // ── 1. LOGIN GATE ──────────────────────────────────────────────────────────
    // Check if user is logged in before opening eSewa
    final token = await _getToken();
    if (token == null) {
      if (context.mounted) _showLoginPrompt(context);
      return;
    }

    // ── 2. INITIATE — get txnId from backend ───────────────────────────────────
    String txnId;
    String amount;
    String productName;

    try {
      final response = await _dio.post(
        '$_baseUrl/payment/initiate',
        data: {'plan': planKey},
        options: await _authOptions(),
      );

      final data = response.data['data'];
      txnId       = data['txnId'];
      amount      = data['amount'].toString();
      productName = data['productName'];

      debugPrint('✅ Payment initiated: txnId=$txnId plan=$planKey amount=$amount');
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        // Token expired or invalid — show login prompt
        if (context.mounted) _showLoginPrompt(context);
      } else if (e.response?.statusCode == 400) {
        // Already on this plan
        if (context.mounted) {
          _showSnackbar(context, e.response?.data['message'] ?? 'Already on this plan');
        }
      } else {
        debugPrint('❌ Initiate failed: ${e.response?.data}');
        if (context.mounted) _showSnackbar(context, 'Could not start payment. Try again.');
      }
      return;
    }

    // ── 3. OPEN ESEWA SDK ──────────────────────────────────────────────────────
    try {
      EsewaFlutterSdk.initPayment(
        esewaConfig: EsewaConfig(
          environment: Environment.test, // 🔁 Change to Environment.live for production
          clientId: kEsewaClientID,
          secretId: kEsewaSecretKey,
        ),
        esewaPayment: EsewaPayment(
          productId:    txnId,        // use backend txnId as productId
          productName:  productName,
          productPrice: amount,
          callbackUrl:  '',
        ),

        onPaymentSuccess: (EsewaPaymentSuccessResult result) async {
          debugPrint('✅ eSewa SDK success — refId: ${result.refId}');

          // Show local notification immediately
          NotificationService.showLocalNotification(
            title: 'Payment Successful!',
            body:  'Verifying your ${planConfig[planKey]?['label']} plan...',
          );

          // Verify + activate on backend
          if (context.mounted) {
            await _verifyAndActivate(
              context:     context,
              result:      result,
              planKey:     planKey,
              txnId:       txnId,
              onSuccess:   onSuccess,
            );
          }
        },

        onPaymentFailure: (data) {
          debugPrint('❌ eSewa payment failed: $data');
          if (context.mounted) {
            _showSnackbar(context, 'Payment failed. Please try again.');
          }
        },

        onPaymentCancellation: (data) {
          debugPrint('🚫 eSewa payment cancelled');
          if (context.mounted) {
            _showSnackbar(context, 'Payment cancelled.');
          }
        },
      );
    } catch (e) {
      debugPrint('⚠️ eSewa SDK exception: $e');
      if (context.mounted) _showSnackbar(context, 'Could not open eSewa. Is it installed?');
    }
  }

  // ─── Verify with backend + activate plan ──────────────────────────────────
  Future<void> _verifyAndActivate({
    required BuildContext context,
    required EsewaPaymentSuccessResult result,
    required String planKey,
    required String txnId,
    required VoidCallback onSuccess,
  }) async {
    try {
      final response = await _dio.post(
        '$_baseUrl/payment/verify-and-activate',
        data: {
          'refId':       result.refId,
          'txnId':       txnId,
          'totalAmount': result.totalAmount,
          'plan':        planKey,
        },
        options: await _authOptions(),
      );

      if (response.statusCode == 200) {
        final planData = response.data['data'];
        debugPrint('⭐ Plan activated: ${planData['plan']} expires: ${planData['planExpiryDate']}');

        // Show success notification
        NotificationService.showLocalNotification(
          title: '💎 Premium Active!',
          body: planData['planExpiryDate'] == null
              ? 'Unlimited access — never expires!'
              : 'Enjoy your ${planConfig[planKey]?['label']} plan!',
        );

        onSuccess(); // tell the UI to refresh
      }
    } on DioException catch (e) {
      debugPrint('❌ Verify/Activate failed: ${e.response?.data}');
      if (context.mounted) {
        _showSnackbar(
          context,
          e.response?.data['message'] ?? 'Verification failed. Contact support with your eSewa ref ID.',
        );
      }
    }
  }

  // ─── Fetch current plan (for account screen countdown) ────────────────────
  Future<Map<String, dynamic>?> fetchPlan() async {
    try {
      final response = await _dio.get(
        '$_baseUrl/payment/plan',
        options: await _authOptions(),
      );
      return response.data['data'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('❌ fetchPlan failed: $e');
      return null;
    }
  }

  // ─── Login prompt dialog ──────────────────────────────────────────────────
  void _showLoginPrompt(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title:   const Text('Login Required'),
        content: const Text('Please log in to purchase a premium plan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/login'); // your login route
            },
            child: const Text('Log In'),
          ),
        ],
      ),
    );
  }

  void _showSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

