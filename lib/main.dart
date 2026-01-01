import 'package:flutter/material.dart';
import 'package:spensr/screen/splash/view/splash_view.dart';


void main() {
  runApp(const SpensrApp());
}

class SpensrApp extends StatelessWidget {
  const SpensrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SplashView(),
    );
  }
}
