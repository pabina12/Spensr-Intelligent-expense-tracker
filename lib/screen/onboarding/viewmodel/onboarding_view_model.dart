import 'package:flutter/material.dart';
import 'package:spensr/localization/localized_strings.dart';
import 'package:spensr/screen/onboarding/view/onboarding_view.dart';
import 'package:stacked/stacked.dart';

class OnboardingViewModel extends IndexTrackingViewModel {
  late final List<Widget> pages;
  final PageController controller = PageController();

  OnboardingViewModel({VoidCallback? onCompleteCallback}) {
    pages = [
      OnboardPage(
        title: LocalizedStrings.onBoardingTitle1,
        description: LocalizedStrings.onBoardingBodyText1,
        imagePath: AssetStrings.onboarding1,
      ),
      OnboardPage(
        title: LocalizedStrings.onBoardingTitle2,
        description: LocalizedStrings.onBoardingBodyText2,
        imagePath: AssetStrings.onboarding2,
      ),
      OnboardPage(
        title: LocalizedStrings.onBoardingTitle3,
        description: LocalizedStrings.onBoardingBodyText3,
        imagePath: AssetStrings.onboarding3,
      ),
    ];
  }

  void skipToEnd() {
    RouterHelper().navigateToGetStartedView();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> handleNext() async {
    if (currentIndex < pages.length - 1) {
      await controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      RouterHelper().navigateToGetStartedView();
    }
  }

  void onSignInPressed() {
    RouterHelper().navigateToLoginView();
  }

  void onStartTrialPressed() {
    RouterHelper().clearStackAndShowTrialView();
  }
}

class RouterHelper {
  void navigateToGetStartedView() {}
  
  void navigateToLoginView() {}
  
  void clearStackAndShowTrialView() {}
}

// Add this class if missing
class AssetStrings {
  static const String onboarding1 = 'assets/images/onboarding1.png';
  static const String onboarding2 = 'assets/images/onboarding2.png';
  static const String onboarding3 = 'assets/images/onboarding3.png';
  static const String brainIcon = 'assets/icons/brain.svg';
  static const String mailIcon = 'assets/icons/mail.svg';
  static const String analyticsIcon = 'assets/icons/analytics.svg';
}