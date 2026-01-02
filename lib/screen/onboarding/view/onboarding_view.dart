import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:spensr/common/ui/custom_gradient_button.dart';
import 'package:spensr/common/ui/custom_text_button.dart';
import 'package:spensr/common/ui/custom_ui_helper.dart';
import 'package:spensr/localization/localized_strings.dart';
import 'package:spensr/screen/onboarding/viewmodel/onboarding_view_model.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:stacked/stacked.dart';

@RoutePage()
class OnboardingView extends StatelessWidget {
  final VoidCallback? onOnboardingComplete;
  const OnboardingView({super.key, this.onOnboardingComplete});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<OnboardingViewModel>.reactive(
      viewModelBuilder: () => OnboardingViewModel(),
      builder: (context, model, child) {
        return Scaffold(
          backgroundColor: AppColors.of(context).onboardingBackground,
          body: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: model.controller,
                  itemCount: model.pages.length,
                  onPageChanged: model.setIndex,
                  itemBuilder: (context, index) => model.pages[index],
                ),
              ),
              xlHSpan,
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(model.pages.length, (index) {
                  bool isActive = index == model.currentIndex;
                  return AnimatedContainer(
                    duration: Duration(milliseconds: 300),
                    margin: EdgeInsets.symmetric(horizontal: 6),
                    height: 6,
                    width: isActive ? 50 : 15,
                    decoration: BoxDecoration(
                      color:
                          isActive
                              ? AppColors.of(context).primary
                              : AppColors.of(context).primaryText,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  );
                }),
              ),
              xlHSpan,
              Container(
                padding: mXPadding,
                height: 40,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    (model.currentIndex == (model.pages.length - 1))
                        ? const SizedBox.shrink()
                        : CustomTextButton(
                          onPressed: model.skipToEnd,
                          child: Text(
                            LocalizedStrings.skip,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                    CustomGradientButton(
                      borderRadius: 30,
                      onPressed: () {
                        model.handleNext(context);
                      },
                      buttonLabel: LocalizedStrings.next,
                    ),
                  ],
                ),
              ),
              SizedBox(height: MediaQuery.paddingOf(context).bottom + 12),
            ],
          ),
        );
      },
    );
  }
}

@RoutePage()
class OnboardPage extends StatelessWidget {
  final String title;
  final String imagePath;
  final String description;

  const OnboardPage({
    super.key,
    required this.title,
    required this.imagePath,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: mPadding,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(height: MediaQuery.of(context).viewPadding.top),
          Expanded(
            child: Container(
              decoration: BoxDecoration(shape: BoxShape.circle),
              child: Center(child: Image.asset(imagePath, fit: BoxFit.cover)),
            ),
          ),
          mHSpan,
          Text(
            title,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w600,
              color: AppColors.of(context).primaryText,
            ),
            textAlign: TextAlign.center,
          ),
          lHSpan,
          Padding(
            padding: const EdgeInsets.all(4).copyWith(bottom: 0),
            child: Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: AppColors.of(context).primaryText,
              ),
            ),
          ),
          mHSpan,
        ],
      ),
    );
  }
}
