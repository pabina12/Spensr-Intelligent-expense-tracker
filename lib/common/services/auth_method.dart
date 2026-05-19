import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'package:spensr/config/api_config.dart';

class NotificationSync {
  static Future<void> updateTokenOnBackend(String email) async {
    String? token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      await http.post(
        Uri.parse(ApiConfig.updateFcmToken),
        body: {
          "email": email,
          "fcmToken": token,
        },
      );
    }
  }
}

class GoogleSignInService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static bool isInitialize = false;

  static Future<void> initSignIn() async {
    if (!isInitialize) {
      await _googleSignIn.initialize(
        serverClientId:
            '1072320667106-fek0mqhkdea8mltab3gddcov736f92go.apps.googleusercontent.com',
      );
    }
    isInitialize = true;
  }

    static Future<UserCredential?> signInWithGoogle() async {
    try {
      // Step 1: Initialize Google Sign-In if not already done
      initSignIn();

      // Step 2: Authenticate with Google — opens the Google account picker
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final idToken = googleUser.authentication.idToken;
      final authorizationClient = googleUser.authorizationClient;

      // Step 3: Get the access token for email + profile scopes
      GoogleSignInClientAuthorization? authorization =
          await authorizationClient.authorizationForScopes(['email', 'profile']);

      final accessToken = authorization?.accessToken;

      if (accessToken == null) {
        // Retry once if access token is null
        final authorization2 = await authorizationClient.authorizationForScopes(
          ['email', 'profile'],
        );
        if (authorization2?.accessToken == null) {
          throw FirebaseAuthException(
            code: "error",
            message: "Could not get access token",
          );
        }
        authorization = authorization2;
      }

     
      final credential = GoogleAuthProvider.credential(
        accessToken: authorization?.accessToken,
        idToken: idToken,
      );

      final UserCredential userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

    

      return userCredential;
    } catch (e) {
      if (kDebugMode) {
        print('GoogleSignInService.signInWithGoogle error: $e');
      }
      rethrow;
    }
  }

  /// Signs out from both Google and Firebase Auth
  static Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      if (kDebugMode) {
        print('Error signing out: $e');
      }
      rethrow;
    }
  }

  /// Returns the currently signed-in Firebase user, or null
  static User? getCurrentUser() {
    return _auth.currentUser;
  }

  

  static Future<void> updateTokenOnBackend(String email) async {
    try {
      String? token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await http.post(
          Uri.parse(ApiConfig.updateFcmToken),
          body: {
            "email": email,
            "fcmToken": token,
          },
        );
        debugPrint("FCM Token synced for $email");
      }
    } catch (e) {
      
      debugPrint("Token sync failed: $e");
    }
  }
}