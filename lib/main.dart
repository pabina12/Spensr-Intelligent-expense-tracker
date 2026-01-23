import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/firebase_options.dart';
import 'package:spensr/screen/splash/view/splash_view.dart';
import 'package:spensr/theme/app_theme_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform, //from firebase_options.dart
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppThemeManager(),
      child: const SpensrApp(),
    ),
  );
}

class SpensrApp extends StatelessWidget {
  const SpensrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: context.watch<AppThemeManager>().theme,
          home: const SplashView(),
        );
      },
    );
  }
}
