import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:spensr/screen/onboarding/view/onboarding_view.dart';
import 'package:spensr/screen/onboarding/viewmodel/onboarding_view_model.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/common/ui/custom_gradient_button.dart';
import 'package:spensr/common/ui/custom_underlined_button.dart';
import 'package:spensr/localization/localized_strings.dart';
import 'package:stacked/stacked.dart';

@RoutePage()
class GetStartedView extends StatelessWidget {
  const GetStartedView({super.key, required Future<Null> Function() onOnboardingComplete});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ViewModelBuilder.reactive(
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

                  /// 🔹 Brand / Title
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

                  /// 🔹 Illustration
                  Expanded(
                    child: Center(
                      child: Image.asset(
                        'assets/images/onboarding1.png', // Fixed: Use actual asset path
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  /// 🔹 Feature Cards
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

                  /// 🔹 Primary CTA
                  CustomGradientButton(
                    borderRadius: 28,
                    onPressed: model.onStartTrialPressed,
                    buttonLabel: LocalizedStrings.startTrial,
                  ),

                  const SizedBox(height: 20),

                  /// 🔹 Secondary CTA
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
                        onPressed: model.onSignInPressed,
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
            // Using FlutterSvg if it's an SVG, otherwise use Image.asset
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
                      colorFilter: ColorFilter.mode(
                        colors.primary,
                        BlendMode.srcIn,
                      ),
                    )
                  : Image.asset(icon),
            ),
            const SizedBox(height: 8),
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