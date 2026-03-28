import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gemma/core/api/flutter_gemma.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shake/shake.dart';
import 'package:spensr/screen/bottom_navigation_screen.dart';
import 'package:spensr/screen/onboarding/view/get_started.dart';
import 'package:spensr/screen/profile/viewmodel/notification_viewmodel.dart';
import 'package:spensr/screen/splash/view/splash_view.dart';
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
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = MyHttpOverrides();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await TokenService.fixEmailIfWrong();
  await NotificationService.initialize();

  FlutterGemma.initialize();

  final themeManager = AppThemeManager();
  await themeManager.loadTheme();

  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser != null && currentUser.email != null) {
    await TokenService.saveUserEmail(currentUser.email!);
    await NotificationService.syncFcmToken(); // ✅ returning user — sync token now
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeManager),
        ChangeNotifierProvider(create: (_) => TransactionService()),
        ChangeNotifierProvider(create: (_) => ProfileViewModel()),
        ChangeNotifierProvider(create: (_) => HomeViewModel()),
        ChangeNotifierProvider(create: (_) => GetTransactionViewModel()),
        ChangeNotifierProvider(
          create: (_) => NotificationViewModel()..startListening(),
        ),
      ],
      child: const SpensrApp(),
    ),
  );
}

class SpensrApp extends StatelessWidget {
  const SpensrApp({super.key});

  Future<bool> _isUserLoggedIn() async {
    await Future.delayed(const Duration(seconds: 3));
    final token = await TokenService.getToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: context.watch<AppThemeManager>().theme,
      
      home: FutureBuilder<bool>(
        future: _isUserLoggedIn(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SplashView();
          }
          if (snapshot.data == true) {
            return const ShakeRefreshWrapper(child: BottomNavigationScreen());
          }
          return const GetStartedView();
        },
      ),
    );
  }
}

class ShakeRefreshWrapper extends StatefulWidget {
  final Widget child;
  const ShakeRefreshWrapper({super.key, required this.child});

  @override
  State<ShakeRefreshWrapper> createState() => _ShakeRefreshWrapperState();
}

class _ShakeRefreshWrapperState extends State<ShakeRefreshWrapper> {
  ShakeDetector? _shakeDetector;

  @override
  void initState() {
    super.initState();
    debugPrint('[SHAKE] Initializing shake detector...');
    _shakeDetector = ShakeDetector.autoStart(
      onPhoneShake: (ShakeEvent event) {
        debugPrint('[SHAKE] Shake detected! event=$event');
        _onShake();
      },
      minimumShakeCount: 2,
      shakeSlopTimeMS: 500,
    );
    debugPrint('[SHAKE] Detector started: $_shakeDetector');
  }

  void _onShake() {
    if (!mounted) return;
    debugPrint('[SHAKE] Refreshing data...');
    context.read<ProfileViewModel>().loadUserData();
    context.read<GetTransactionViewModel>().getSyncedTransactions();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🔄 Refreshed!'),
        duration: Duration(seconds: 1),
        backgroundColor: Colors.blueAccent,
      ),
    );
  }

  @override
  void dispose() {
    _shakeDetector?.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}