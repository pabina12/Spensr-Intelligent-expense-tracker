import 'package:flutter/material.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/theme/app_gradients.dart';

class SpensrCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color? color;

  const SpensrCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = 16,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: colors.cardDecoration(radius: radius, color: color),
      child: child,
    );
  }
}

/// Gradient balance hero card from the Figma home dashboard.
class BalanceHeroCard extends StatelessWidget {
  final String label;
  final String amount;
  final String? subtitle;

  const BalanceHeroCard({
    super.key,
    required this.label,
    required this.amount,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppGradients.balanceCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1565C0).withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.85),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.7),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Income / expense summary tile.
class SummaryTile extends StatelessWidget {
  final String label;
  final String amount;
  final bool isIncome;

  const SummaryTile({
    super.key,
    required this.label,
    required this.amount,
    required this.isIncome,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final valueColor = isIncome ? colors.incomeColor : colors.expenseColor;
    final prefix = isIncome ? '+' : '-';

    return SpensrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: colors.disabledText)),
          const SizedBox(height: 4),
          Text(
            '$prefix$amount',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
