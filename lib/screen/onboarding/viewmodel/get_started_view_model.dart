// get_started_view_model.dart
import 'package:flutter/cupertino.dart';
import 'package:stacked/stacked.dart';
import 'package:spensr/screen/authentication/view/login_page.dart';
import 'package:spensr/screen/trial/view/trial.dart';

class GetStartedViewModel extends BaseViewModel {
  
  void onStartTrialPressed(BuildContext context) {
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => const TrialPage(),
      ),
    );
  }

  void onSignInPressed(BuildContext context) {
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => const LoginPage(),
      ),
    );
  }
}