import 'package:dio/dio.dart';
import 'package:esewa_flutter_sdk/esewa_flutter_sdk.dart';
import 'package:esewa_flutter_sdk/esewa_config.dart';
import 'package:esewa_flutter_sdk/esewa_payment.dart';
import 'package:esewa_flutter_sdk/esewa_payment_success_result.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:spensr/config/api_config.dart';
import 'package:spensr/constant/esewa.dart';
import 'package:spensr/services/notification_service.dart';
import 'package:spensr/services/token_service.dart';

final String _baseUrl = ApiConfig.baseUrl+'/api'; // Base URL for backend API (without trailing slash)

class Esewa {
  final Dio _dio = Dio();

  Future<String?> _getAuthToken() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      try {
        final token = await firebaseUser.getIdToken(true);
        if (token != null && token.isNotEmpty) return token;
      } catch (e) {
        debugPrint('⚠️ Firebase token error: $e');
      }
    }
    return await TokenService.getToken();
  }

  Future<void> pay({
    required String productId,
    required String productName,
    required String productPrice,
    required String email,
    required String planName,
    required VoidCallback onVerifySuccess,
  }) async {
    // LOGIN GATE — block eSewa if not logged in
    final token = await _getAuthToken();
    if (token == null || token.isEmpty) {
      debugPrint('🚫 Blocked — user not logged in');
      return;
    }

    try {
      EsewaFlutterSdk.initPayment(
        esewaConfig: EsewaConfig(
          environment: Environment.test,
          clientId: kEsewaClientID,
          secretId: kEsewaSecretKey,
        ),
        esewaPayment: EsewaPayment(
          productId: productId,
          productName: productName,
          productPrice: productPrice,
          callbackUrl: '',
        ),
        onPaymentSuccess: (EsewaPaymentSuccessResult result) async {
          debugPrint('✅ eSewa SDK SUCCESS — refId: ${result.refId}');
          NotificationService.showLocalNotification(
            title: 'Payment Successful!',
            body: 'Ref ID: ${result.refId}. Spensr $planName is now active.',
          );
          await _verifyThenActivate(result, token, planName, onVerifySuccess);
        },
        onPaymentFailure: (data) => debugPrint('❌ eSewa FAILURE: $data'),
        onPaymentCancellation: (data) => debugPrint('🚫 eSewa CANCELLED'),
      );
    } catch (e) {
      debugPrint('⚠️ eSewa SDK exception: $e');
    }
  }

  Future<void> _verifyThenActivate(
    EsewaPaymentSuccessResult result,
    String token,
    String planName,
    VoidCallback onVerifySuccess,
  ) async {
    // Verify with eSewa
    try {
      await _dio.get(
        'https://rc.esewa.com.np/mobile/transaction',
        queryParameters: {
          'txnRefId': result.refId,
          'amount': result.totalAmount,
          'productId': result.productId,
          'scd': 'EPAYTEST',
        },
      );
    } catch (e) {
      debugPrint('⚠️ eSewa verify sandbox fallback: $e');
      // Continue in test mode
    }

    // Activate on backend WITH token
    await _activateOnBackend(token, planName);
    onVerifySuccess();
  }

  Future<void> _activateOnBackend(String token, String plan) async {
    try {
      debugPrint('🚀 Activating $plan on backend with token...');
      final response = await _dio.post(
        '$_baseUrl/transactions/activate-premium',
        data: {'plan': plan},
        options: Options(headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        }),
      );
      if (response.statusCode == 200) {
        debugPrint('⭐ Backend: $plan activated');
      }
    } on DioException catch (e) {
      debugPrint('❌ Backend activation error: ${e.response?.data}');
    }
  }
}

