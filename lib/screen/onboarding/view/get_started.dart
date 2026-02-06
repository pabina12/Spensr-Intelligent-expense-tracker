import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:spensr/screen/authentication/view/login_page.dart';
import 'package:spensr/screen/trial/view/trial.dart';
import 'package:stacked/stacked.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/common/ui/custom_gradient_button.dart';
import 'package:spensr/common/ui/custom_underlined_button.dart';
import 'package:spensr/localization/localized_strings.dart';
import 'package:spensr/screen/onboarding/viewmodel/onboarding_view_model.dart';

class GetStartedView extends StatelessWidget {
  const GetStartedView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ViewModelBuilder<OnboardingViewModel>.reactive(
      viewModelBuilder: () => OnboardingViewModel(),
      builder: (context, model, _) {
        return Scaffold(
          backgroundColor: colors.onboardingBackground,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 24),
                  // Logo
                  Text(
                    'Spensr',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Title
                  Text(
                    LocalizedStrings.getStartedTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      height: 1.4,
                      color: colors.primaryText.withOpacity(0.9),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Main Image
                  Expanded(
                    child: Center(
                      child: Image.asset(
                        'assets/images/onboarding1.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Feature Cards
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      FeatureCard(
                        icon: 'assets/icons/brain.svg',
                        title: LocalizedStrings.smartBudget,
                      ),
                      FeatureCard(
                        icon: 'assets/icons/mail.svg',
                        title: LocalizedStrings.automatedBill,
                      ),
                      FeatureCard(
                        icon: 'assets/icons/analytics.svg',
                        title: LocalizedStrings.weeklyInvoice,
                      ),
                    ],
                  ),
                  const SizedBox(height: 36),
                  // Start Trial Button - Updated to navigate to TrialPage
                  CustomGradientButton(
                    borderRadius: 28,
                    onPressed: () {
                      // Navigate to TrialPage
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const TrialPage(),
                        ),
                      );
                    },
                    buttonLabel: LocalizedStrings.startTrial,
                  ),
                  const SizedBox(height: 20),
                  // Already have an account section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        LocalizedStrings.alreadyHaveAnAccount,
                        style: TextStyle(
                          color: colors.primaryText.withOpacity(0.7),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 4),
                      CustomUnderlinedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginPage(),
                            ),
                          );
                        },
                        buttonLabel: LocalizedStrings.signIn,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class FeatureCard extends StatelessWidget {
  final String icon;
  final String title;

  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon Container
           // Inside FeatureCard's build method
Container(
  width: 40,
  height: 40,
  padding: const EdgeInsets.all(8),
  decoration: BoxDecoration(
    color: colors.primary.withOpacity(0.1),
    shape: BoxShape.circle,
  ),
  child: icon.endsWith('.svg')
      ? SvgPicture.asset(
          icon,
          height: 24, // Add explicit height
          width: 24,  // Add explicit width
          fit: BoxFit.contain, // Ensure it stays within bounds
          colorFilter: ColorFilter.mode(
            colors.primary,
            BlendMode.srcIn,
          ),
        )
      : Image.asset(icon),
),
            const SizedBox(height: 8),
            // Title
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: colors.primaryText.withOpacity(0.8),
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}