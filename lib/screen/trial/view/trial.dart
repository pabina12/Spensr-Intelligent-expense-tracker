import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:spensr/screen/subscription/view/premium_page.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/common/ui/custom_gradient_button.dart';
import 'package:spensr/localization/localized_strings.dart';

class TrialPage extends StatelessWidget {
  const TrialPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.onboardingBackground,
      body: Stack(
        children: [
          // 1. Bottom Gradient Background Image
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Image.asset(
              'assets/images/buttom_wave.png',
              fit: BoxFit.fitWidth,
              alignment: Alignment.bottomCenter,
            ),
          ),

          // 2. Cross (Close) Button
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            right: 20,
            child: IconButton(
              icon: Icon(
                Icons.close,
                color: Colors.white.withOpacity(0.6),
                size: 28,
              ),
              onPressed: () {
                Navigator.pop(context); // Close the trial page
              },
            ),
          ),

          // 3. Foreground Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 20),

                  // App Name Logo
                  Text(
                    LocalizedStrings.appName,
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Header Title
                  Text(
                    "${LocalizedStrings.howYour7Day}\n${LocalizedStrings.freeTrialWorks}",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),

                  const SizedBox(height: 50),

                  // Timeline Steps
                  Expanded(
                    child: Stack(
                      children: [
                        // Vertical Line for the Timeline
                        Positioned(
                          left: 17,
                          top: 20,
                          bottom: 110,
                          child: Container(
                            width: 2,
                            color: Colors.white.withOpacity(0.15),
                          ),
                        ),

                        Column(
                          children: [
                            _buildStep(
                              context,
                              index: 1,
                              title: LocalizedStrings.downloadCompleted,
                              description: LocalizedStrings.succesfullyDownload,
                              isCompleted: true,
                            ),
                            const SizedBox(height: 40),
                            _buildStep(
                              context,
                              index: 2,
                              title: LocalizedStrings.getInstantAccess,
                              description: LocalizedStrings.get7DayTrial,
                              isActive: true,
                            ),
                            const SizedBox(height: 40),
                            _buildStep(
                              context,
                              index: 3,
                              title: LocalizedStrings.trialEnds,
                              description: LocalizedStrings.trialEndsText,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // 4. Start Free Trial Button
                  Padding(
                    padding: const EdgeInsets.only(bottom: 60.0),
                    child: SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: CustomGradientButton(
                        borderRadius: 30,
                        // Update the onPressed in trial.dart
onPressed: () {
  // Get the current user email to pass it along
  final String email = FirebaseAuth.instance.currentUser?.email ?? '';

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => PremiumPage(userEmail: email), // Remove 'const' here
    ),
  );
},
                        buttonLabel: LocalizedStrings.startFreeTrial,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(
    BuildContext context, {
    required int index,
    required String title,
    required String description,
    bool isCompleted = false,
    bool isActive = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step Indicator Circle
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted || isActive ? const Color(0xFF00B4D8) : const Color(0xFF2D3250),
            border: Border.all(
              color: isCompleted || isActive ? Colors.cyanAccent.withOpacity(0.3) : Colors.transparent,
              width: 4,
            ),
          ),
          child: Center(
            child: isCompleted
                ? const Icon(Icons.check, color: Colors.black, size: 20)
                : Text(
                    '$index',
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),

        const SizedBox(width: 20),

        // Text Content
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.6),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}