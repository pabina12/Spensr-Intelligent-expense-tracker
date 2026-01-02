import 'package:flutter/material.dart';
import 'package:spensr/screen/onboarding/view/get_started.dart' show GetStartedView;
import 'package:stacked/stacked.dart';
import 'package:spensr/screen/onboarding/view/onboarding_view.dart';
// import 'package:spensr/screen/get_started/view/get_started_view.dart';
import 'package:spensr/localization/localized_strings.dart';

class OnboardingViewModel extends IndexTrackingViewModel {
      void skipToEnd() {
        controller.jumpToPage(pages.length - 1);
        notifyListeners();
      }
    void onStartTrialPressed() {
      // TODO: Implement navigation or trial logic
      debugPrint('Start Trial Pressed');
    }

    void onSignInPressed() {
      // TODO: Implement navigation to sign in
      debugPrint('Sign In Pressed');
    }
  final PageController controller = PageController();

  late final List<Widget> pages;

  OnboardingViewModel() {
    pages = [
      OnboardPage(
        title: LocalizedStrings.onBoardingTitle1,
        description: LocalizedStrings.onBoardingBodyText1,
        imagePath: 'assets/images/onboarding1.png',
      ),
      OnboardPage(
        title: LocalizedStrings.onBoardingTitle2,
        description: LocalizedStrings.onBoardingBodyText2,
        imagePath: 'assets/images/onboarding2.png',
      ),
      OnboardPage(
        title: LocalizedStrings.onBoardingTitle3,
        description: LocalizedStrings.onBoardingBodyText3,
        imagePath: 'assets/images/onboarding3.png',
      ),
    ];
  }

  Future<void> handleNext(BuildContext context) async {
    if (currentIndex < pages.length - 1) {
      await controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const GetStartedView(),
        ),
      );
    }
  }

  void skip(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const GetStartedView(),
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}
