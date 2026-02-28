import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:spensr/screen/bottom_navigation_screen.dart';

// Screens
import 'package:spensr/screen/onboarding/view/get_started.dart';
import 'package:spensr/screen/splash/view/splash_view.dart';

// ViewModels & Services
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/screen/home/viewmodel/home_viewmodel.dart';
import 'package:spensr/services/notification_service.dart';
import 'package:spensr/services/token_service.dart';
import 'package:spensr/services/transaction_service.dart';
import 'package:spensr/theme/app_theme_manager.dart';
import 'package:spensr/firebase_options.dart';

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }
}
Future<User?> _getInitialUser() async {
  await Future.delayed(const Duration(seconds: 3));
  
  final firebaseUser = FirebaseAuth.instance.currentUser;
  if (firebaseUser == null) return null;
  
  // ✅ Check if we have a JWT — if not, treat as logged out
  final jwt = await TokenService.getToken();
  if (jwt == null || jwt.isEmpty) {
    // Sign out of Firebase too so they go through login flow
    await FirebaseAuth.instance.signOut();
    return null;
  }
  
  return firebaseUser;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = MyHttpOverrides();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await NotificationService.initialize();
  final themeManager = AppThemeManager();
  await themeManager.loadTheme();
  // Sync session on startup
  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser != null && currentUser.email != null) {
    await TokenService.saveUserEmail(currentUser.email!);
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeManager),
        ChangeNotifierProvider(create: (_) => AppThemeManager()),
        ChangeNotifierProvider(create: (_) => TransactionService()),
        ChangeNotifierProvider(create: (_) => ProfileViewModel()),
        ChangeNotifierProvider(create: (_) => HomeViewModel()),
        ChangeNotifierProvider(create: (_) => GetTransactionViewModel()),
      ],
      child: const SpensrApp(),
    ),
  );
}
class SpensrApp extends StatelessWidget {
  const SpensrApp({super.key});

  // Helper function to simulate a splash delay
  Future<User?> _getInitialUser() async {
    // Wait for 3 seconds to show off your splash screen
    await Future.delayed(const Duration(seconds: 3));
    return FirebaseAuth.instance.currentUser;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: context.watch<AppThemeManager>().theme,
      // Change from StreamBuilder to FutureBuilder to force the delay
      home: FutureBuilder<User?>(
        future: _getInitialUser(),
        builder: (context, snapshot) {
          // While the 3 seconds are ticking, show Splash
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SplashView();
          }

          // After 3 seconds, decide where to go
          if (snapshot.hasData) {
            return const BottomNavigationScreen();
          }

          return const GetStartedView();
        },
      ),
    );
  }
}