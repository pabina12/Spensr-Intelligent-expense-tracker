import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gemma/core/api/flutter_gemma.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:spensr/screen/bottom_navigation_screen.dart';
import 'package:spensr/screen/onboarding/view/get_started.dart';
import 'package:spensr/screen/onboarding/view/onboarding_view.dart';
import 'package:spensr/screen/onboarding/view/currency_picker_screen.dart';
import 'package:spensr/screen/profile/viewmodel/notification_viewmodel.dart';
import 'package:spensr/screen/splash/view/splash_view.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/screen/home/viewmodel/home_viewmodel.dart';
import 'package:spensr/services/notification_service.dart';
import 'package:spensr/services/token_service.dart';
import 'package:spensr/services/transaction_service.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/theme/app_theme.dart';
import 'package:spensr/theme/app_theme_manager.dart';
import 'package:spensr/firebase_options.dart';
import 'package:spensr/services/budget_service.dart';
import 'package:spensr/services/currency_service.dart';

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

  final themeManager     = AppThemeManager();
  final currencyProvider = CurrencyProvider();

  await themeManager.loadTheme();
  await currencyProvider.load();

  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser != null && currentUser.email != null) {
    await TokenService.saveUserEmail(currentUser.email!);
    await NotificationService.syncFcmToken();
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeManager),
        ChangeNotifierProvider.value(value: currencyProvider),
        ChangeNotifierProvider(create: (_) => TransactionService()),
        ChangeNotifierProvider(create: (_) => ProfileViewModel()),
        ChangeNotifierProvider(create: (_) => HomeViewModel()),
        ChangeNotifierProvider(create: (_) => GetTransactionViewModel()),
        ChangeNotifierProvider(create: (_) => BudgetService()),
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

  Future<_AppStartState> _resolveStartState() async {
    await Future.delayed(const Duration(seconds: 3));

    final token         = await TokenService.getToken();
    final isLoggedIn    = token != null && token.isNotEmpty;
    final needsCurrency = await CurrencyProvider().isFirstTime();

    return _AppStartState(
      isLoggedIn:    isLoggedIn,
      needsCurrency: needsCurrency,
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeManager = context.watch<AppThemeManager>();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(AppColors.light()),
      darkTheme: AppTheme.dark(AppColors.dark()),
      themeMode: themeManager.isDark ? ThemeMode.dark : ThemeMode.light,
      home: FutureBuilder<_AppStartState>(
        future: _resolveStartState(),
        builder: (context, snapshot) {
          // ── Still loading — show splash ──────────────────────────────────
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SplashView();
          }

          final state = snapshot.data;

          // ── Logged in — go straight to app ──────────────────────────────
          if (state?.isLoggedIn == true) {
            return const BottomNavigationScreen();
          }

          // ── Not logged in + no currency chosen yet — pick currency first ─
          if (state?.needsCurrency == true) {
            return const CurrencyPickerScreen();
          }

          // ── Not logged in + currency already set — show onboarding ───────
          return const OnboardingView();
        },
      ),
    );
  }
}

/// Simple data class to carry both flags out of the async resolve
class _AppStartState {
  final bool isLoggedIn;
  final bool needsCurrency;

  const _AppStartState({
    required this.isLoggedIn,
    required this.needsCurrency,
  });
}