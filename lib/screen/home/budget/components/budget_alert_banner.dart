// lib/widgets/budget_alert_banner.dart

import 'package:flutter/material.dart';
import 'package:spensr/screen/home/budget/viewmodel/budget_model.dart';
import 'package:spensr/services/currency_service.dart';
import 'package:provider/provider.dart';

class BudgetAlertBanner extends StatelessWidget {
  final BudgetModel budget;

  const BudgetAlertBanner({Key? key, required this.budget}) : super(key: key);

  static void show(BuildContext context, BudgetModel budget) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: BudgetAlertBanner(budget: budget),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency    = context.watch<CurrencyProvider>().symbol;
    final isExceeded  = budget.isExceeded;
    final color       = isExceeded ? Colors.red.shade800 : Colors.orange.shade800;
    final icon        = isExceeded ? Icons.money_off_rounded : Icons.warning_amber_rounded;
    final title       = isExceeded
        ? '🚨 Budget Exceeded!'
        : '⚠️ Budget Alert (${budget.alertThreshold}% reached)';

    final spentText   = '$currency${(budget.spent ?? 0).toStringAsFixed(2)}';
    final limitText   = '$currency${(budget.limitAmount ?? 0).toStringAsFixed(2)}';
    final budgetName  = budget.budgetType;
    final periodLabel = budget.periodLabel;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$budgetName ($periodLabel): $spentText / $limitText',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}