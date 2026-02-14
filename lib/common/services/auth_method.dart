import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
class NotificationSync {
  static Future<void> updateTokenOnBackend(String email) async {
    // 1. Get the FCM Token from Firebase
    String? token = await FirebaseMessaging.instance.getToken();

    if (token != null) {
      // 2. Send it to your Node.js server
      await http.post(
        Uri.parse("http://10.0.2.2:5000/auth/update-fcm-token"),
        body: {
          "email": email,
          "fcmToken": token,
        },
      );
    }
  }
}

// Google Sign-In Service Class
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
  
  // Sign in with Google
  static Future<UserCredential?> signInWithGoogle() async {
    try {
      initSignIn();
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final idToken = googleUser.authentication.idToken;
      final authorizationClient = googleUser.authorizationClient;
      GoogleSignInClientAuthorization? authorization = await authorizationClient
          .authorizationForScopes(['email', 'profile']);
      final accessToken = authorization?.accessToken;
      if (accessToken == null) {
        final authorization2 = await authorizationClient.authorizationForScopes(
          ['email', 'profile'],
        );
        if (authorization2?.accessToken == null) {
          throw FirebaseAuthException(code: "error", message: "error");
        }
        authorization = authorization2;
      }
      final credential = GoogleAuthProvider.credential(
        accessToken: accessToken,
        idToken: idToken,
      );
      final UserCredential userCredential = await FirebaseAuth.instance
          .signInWithCredential(credential);
      final User? user = userCredential.user;
      if (user != null) {
        final userDoc = FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid);
        final docSnapshot = await userDoc.get();
        if (!docSnapshot.exists) {
          await userDoc.set({
            'uid': user.uid,
            'name': user.displayName ?? '',
            'email': user.email ?? '',
            'photoURL': user.photoURL ?? '',
            'provider': 'google',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      return userCredential;
    } catch (e) {
      if (kDebugMode) {
        print('Error: $e');
      }
      rethrow;
    }
  }
  // Sign out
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
  // Get current user
  static User? getCurrentUser() {
    return _auth.currentUser;
  }
  static Future<void> updateTokenOnBackend(String email) async {
  try {
    String? token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      // Use your actual backend URL here
      final url = Uri.parse("http://10.0.2.2:5000/auth/update-fcm-token");
      await http.post(
        url,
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