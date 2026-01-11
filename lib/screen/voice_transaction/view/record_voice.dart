import 'package:flutter/material.dart';
import 'package:spensr/common/ui/custom_keyboard_hide.dart';
import 'package:spensr/common/ui/custom_scaffold.dart';
import 'package:spensr/screen/text_transaction/view/add_transaction_view.dart';
// import 'package:spensr/screen/text_transaction/view/add_transaction_view.dart'; // Import the TransactionPage
import 'package:stacked/stacked.dart';

class RecordVoiceView extends StatelessWidget {
  final VoidCallback? onAdded;

  const RecordVoiceView({super.key, this.onAdded});

  @override
  Widget build(BuildContext context) {
    return CustomKeyboardHide(
      child: CustomScaffold(
        floating: true,
        onFabPressed: () async {
          // Trigger the callback or navigate to the TransactionPage when the + button is pressed
          onAdded?.call();

          // Navigate to the TransactionPage directly
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => TransactionPage()), // Direct navigation to TransactionPage
          );
        },
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // New UI without mic animation (using a simple plus icon)
              Icon(
                Icons.add_circle,
                size: 80,
                color: Colors.blue,
              ),

              const SizedBox(height: 28),

              /// Status text
              const Text(
                'Tap the + to add a transaction',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 8),

              /// Subtitle
              Text(
                'Say something like “Coffee 5 dollars”',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 20),

              /// Brand tagline
              const Text(
                "Just say it, we'll track it.",
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RecordVoiceViewModel extends BaseViewModel {
  // Removed the mic listening functionality as it's no longer needed
}
