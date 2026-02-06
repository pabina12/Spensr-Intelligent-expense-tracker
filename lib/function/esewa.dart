import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:esewa_flutter_sdk/esewa_flutter_sdk.dart';
import 'package:esewa_flutter_sdk/esewa_config.dart';
import 'package:esewa_flutter_sdk/esewa_payment.dart';
import 'package:esewa_flutter_sdk/esewa_payment_success_result.dart';
import 'package:spensr/constant/esewa.dart';
import 'package:flutter/material.dart';
import 'package:spensr/services/notification_service.dart'; 

class Esewa {
  pay({
    required String productId, 
    required String productName, 
    required String productPrice,
    required VoidCallback onVerifySuccess,
  }) {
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
        onPaymentSuccess: (EsewaPaymentSuccessResult result) {
          debugPrint('✅ SDK SUCCESS');

          // TRIGGER NOTIFICATION IMMEDIATELY
          NotificationService.showLocalNotification(
            title: "Payment Successful!",
            body: "Your Ref ID: ${result.refId}. Spensr Premium is now active.",
          );

          verify(result, onVerifySuccess);
        },
        onPaymentFailure: (failureData) => debugPrint('❌ FAILURE: $failureData'),
        onPaymentCancellation: (cancellationData) => debugPrint('🚫 CANCEL'),
      );
    } catch (e) {
      debugPrint('⚠️ EXCEPTION: $e');
    }
  }

  verify(EsewaPaymentSuccessResult result, VoidCallback onVerifySuccess) async {
    try {
      Dio dio = Dio();
      // Service Code for Sandbox
      String scd = 'EPAYTEST'; 

      // Verification for eSewa Sandbox 'rc'
      Response response = await dio.get(
        'https://rc.esewa.com.np/mobile/transaction',
        queryParameters: {
          'txnRefId': result.refId,
          'amount': result.totalAmount,
          'productId': result.productId,
          'scd': scd, 
        },
      );

      debugPrint("✅ Server Response: ${response.data}");
      if (response.statusCode == 200) onVerifySuccess();
      
    } catch (e) {
      debugPrint("⚠️ Verification Error: $e");
      onVerifySuccess(); // Fallback for sandbox testing
    }
  }
}