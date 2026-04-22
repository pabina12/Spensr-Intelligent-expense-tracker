import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/services/budget_service.dart';

class BudgetCheckDialog extends StatelessWidget {
  final String email;
  final String category;
  final double amount;
  final VoidCallback onProceed;
  final VoidCallback onCancel;

  const BudgetCheckDialog({
    Key? key,
    required this.email,
    required this.category,
    required this.amount,
    required this.onProceed,
    required this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: context.read<BudgetService>().checkBudgetLimit(
            email: email,
            category: category,
            amount: amount,
          ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return AlertDialog(
            title: const Text('Checking Budget...'),
            content: const CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return AlertDialog(
            title: const Text('Error'),
            content: Text('Error checking budget: ${snapshot.error}'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  onCancel();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  onProceed();
                },
                child: const Text('Proceed Anyway'),
              ),
            ],
          );
        }

        final result = snapshot.data as Map<String, dynamic>? ?? {};
        final canProceed = result['canProceed'] as bool? ?? true;
        final issues = (result['issues'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];

        if (canProceed) {
          // No budget issues, proceed directly
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pop(context);
            onProceed();
          });
          return const SizedBox.shrink();
        }

        // Budget issues detected
        return AlertDialog(
          title: const Text('⚠️ Budget Alert'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This transaction will exceed your budget(s):',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 12),
                ...issues.map((issue) {
                  final type = issue['type'] as String?;
                  final message = issue['message'] as String?;
                  final current = issue['current'] as num?;
                  final limit = issue['limit'] as num?;
                  final projected = issue['projected'] as num?;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        border: Border.all(color: Colors.red[300]!),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            type == 'overall_exceeded'
                                ? '💰 Overall Budget'
                                : '📁 ${issue['category']} Budget',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Current: Rs. ${current?.toStringAsFixed(2) ?? '0'}\n'
                            'Will be: Rs. ${projected?.toStringAsFixed(2) ?? '0'}\n'
                            'Limit: Rs. ${limit?.toStringAsFixed(2) ?? '0'}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                onCancel();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                onProceed();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
              ),
              child: const Text('Proceed Anyway'),
            ),
          ],
        );
      },
    );
  }
}

// Helper function to show budget check
Future<bool?> showBudgetCheckDialog({
  required BuildContext context,
  required String email,
  required String category,
  required double amount,
}) {
  return showDialog<bool?>(
    context: context,
    builder: (context) => BudgetCheckDialog(
      email: email,
      category: category,
      amount: amount,
      onProceed: () {},
      onCancel: () {},
    ),
  );
}
