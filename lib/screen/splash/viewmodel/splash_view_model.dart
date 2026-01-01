// import 'package:auto_route/auto_route.dart';
// import 'package:flutter/services.dart';
// import 'package:stacked/stacked.dart' hide StackRouter;
// import 'package:spensr/services/auth_service.dart';
// import 'package:spensr/services/cache_service.dart';
// import 'package:spensr/services/database_service.dart';
// import 'package:spensr/services/user_data_service.dart';

// class SplashViewModel extends BaseViewModel {
//   final LocalCacheService _cacheService;
//   final UserDataService _userDataService;
//   final DatabaseService _databaseService;
//   final AuthService _authService;
  
//   SplashViewModel({
//     required LocalCacheService cacheService,
//     required UserDataService userDataService,
//     required DatabaseService databaseService,
//     required AuthService authService,
//   }) : _cacheService = cacheService,
//        _userDataService = userDataService,
//        _databaseService = databaseService,
//        _authService = authService;

//   Future<void> initializeApp(StackRouter router) async {
//     setBusy(true);
    
//     try {
//       /// 🔒 Lock orientation to portrait
//       await SystemChrome.setPreferredOrientations([
//         DeviceOrientation.portraitUp,
//         DeviceOrientation.portraitDown,
//       ]);

//       /// ⏳ Give splash screen time to display
//       await Future.delayed(const Duration(milliseconds: 800));

//       /// 📦 Initialize services in parallel for better performance
//       await _initializeServices();

//       /// 🚦 Determine initial route based on app state
//       final initialRoute = await _determineInitialRoute();
      
//       /// 🔄 Navigate to appropriate screen
//       router.replaceAll([initialRoute]);
      
//     } catch (error, stackTrace) {
//       /// 🚨 Handle initialization errors gracefully
//       _handleInitializationError(error, stackTrace, router);
//     } finally {
//       setBusy(false);
//     }
//   }

//   Future<void> _initializeServices() async {
//     /// Initialize services in parallel where possible
//     await Future.wait([
//       // 1. Initialize local cache
//       _cacheService.initialize(),
      
//       // 2. Initialize database
//       _databaseService.initialize(),
      
//       // 3. Check authentication status
//       _authService.checkAuthStatus(),
//     ]);
    
//     // 4. Load cached user data if available
//     if (_authService.isAuthenticated) {
//       await _userDataService.loadUserData();
//     }
//   }

//   Future<PageRouteInfo> _determineInitialRoute() async {
//     /// Check trial status
//     final bool isTrialStarted = await _cacheService.getTrialStarted();
//     final bool hasCompletedOnboarding = await _cacheService.getOnboardingCompleted();
    
//     /// Decision tree for initial routing
//     if (_authService.isAuthenticated) {
//       // User is logged in - go to main app
//       return const CustomBottomBarRoute();
      
//     } else if (isTrialStarted) {
//       // Trial started but not logged in - go to main app with trial limitations
//       return const CustomBottomBarRoute();
      
//     } else if (!hasCompletedOnboarding) {
//       // First time user - show onboarding
//       return const OnboardingRoute();
      
//     } else {
//       // Returning user who completed onboarding but not logged in
//       // Could go to login or get-started screen
//       return const GetStartedRoute();
//     }
//   }

//   void _handleInitializationError(
//     dynamic error, 
//     StackTrace stackTrace, 
//     StackRouter router
//   ) {
//     // Log the error
//     print('Initialization error: $error\n$stackTrace');
    
//     // You could navigate to an error screen
//     // router.replaceAll([ErrorRoute(error: error.toString())]);
    
//     // Or fallback to a safe route
//     router.replaceAll([
//       const OnboardingRoute(), // Safe fallback
//     ]);
//   }
// }