import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/services/budget_service.dart';

class BudgetSummaryWidget extends StatelessWidget {
  final String email;

  const BudgetSummaryWidget({
    Key? key,
    required this.email,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<BudgetService>(
      builder: (context, budgetService, _) {
        if (budgetService.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (budgetService.budgets.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Budget Status',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  ...budgetService.budgets.map((budget) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _buildBudgetChip(budget),
                    );
                  }).toList(),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  Widget _buildBudgetChip(budget) {
    final statusColor = budget.isExceeded
        ? Colors.red
        : budget.isNearLimit
            ? Colors.orange
            : Colors.green;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        border: Border.all(color: statusColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            budget.budgetType,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: statusColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${budget.percentageUsed.toStringAsFixed(0)}% • Rs. ${(budget.spent ?? 0).toStringAsFixed(0)}/${(budget.limitAmount ?? 0).toStringAsFixed(0)}',
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }
}
