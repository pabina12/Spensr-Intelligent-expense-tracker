import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gemma/core/api/flutter_gemma.dart';
import 'package:hive_flutter/hive_flutter.dart';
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
  await Hive.initFlutter(); // ✅ Hive initialized before anything else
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
        ChangeNotifierProvider(
  create: (context) {
    final txService = context.read<TransactionService>();
    final getVm = GetTransactionViewModel();
    getVm.attachTransactionService(txService);
    txService.onTransactionsUpdated = () {
      getVm.getSyncedTransactions();
    };
    return getVm;
  },
),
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

  @override
  Widget build(BuildContext context) {
    final themeManager = context.watch<AppThemeManager>();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(AppColors.light()),
      darkTheme: AppTheme.dark(AppColors.dark()),
      themeMode: themeManager.isDark ? ThemeMode.dark : ThemeMode.light,
      home: const _ConnectivityWrapper(),
    );
  }
}

class _ConnectivityWrapper extends StatefulWidget {
  const _ConnectivityWrapper();

  @override
  State<_ConnectivityWrapper> createState() => _ConnectivityWrapperState();
}

class _ConnectivityWrapperState extends State<_ConnectivityWrapper> {
  @override
  void initState() {
    super.initState();

    
    Connectivity().onConnectivityChanged.listen((results) {
      final isOnline = results is List
          ? !(results as List).contains(ConnectivityResult.none)
          : results != ConnectivityResult.none;
      if (isOnline) {
        final transactionService = Provider.of<TransactionService>(
          context,
          listen: false,
        );
        transactionService.syncPendingTransactions();
        transactionService.fetchTransactions(); // refresh from server
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AppStartState>(
      future: _resolveStartState(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashView();
        }

        final state = snapshot.data;

        if (state?.isLoggedIn == true) {
          return const BottomNavigationScreen();
        }

        if (state?.needsCurrency == true) {
          return const CurrencyPickerScreen();
        }

        return const OnboardingView();
      },
    );
  }

  Future<_AppStartState> _resolveStartState() async {
    await Future.delayed(const Duration(seconds: 3));
    final token         = await TokenService.getToken();
    final isLoggedIn    = token != null && token.isNotEmpty;
    final needsCurrency = await CurrencyProvider().isFirstTime();
    return _AppStartState(isLoggedIn: isLoggedIn, needsCurrency: needsCurrency);
  }
}

class _AppStartState {
  final bool isLoggedIn;
  final bool needsCurrency;

  const _AppStartState({
    required this.isLoggedIn,
    required this.needsCurrency,
  });
}