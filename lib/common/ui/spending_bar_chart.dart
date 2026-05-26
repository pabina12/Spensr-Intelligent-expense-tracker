import 'package:flutter/material.dart';
import 'package:spensr/theme/app_colors.dart';

class BarChartEntry {
  final String label;
  final double expense;
  final double income;

  const BarChartEntry({
    required this.label,
    this.expense = 0,
    this.income = 0,
  });

  bool get hasData => expense > 0 || income > 0;
}

/// Bar chart where tapping a bar group notifies [onBarTapped] with the index.
class SpendingBarChart extends StatelessWidget {
  final String title;
  final List<BarChartEntry> entries;
  final String currency;
  final String emptyMessage;
  final int? selectedIndex;
  final ValueChanged<int>? onBarTapped;

  const SpendingBarChart({
    super.key,
    required this.title,
    required this.entries,
    required this.currency,
    this.emptyMessage = 'No spending data for this period',
    this.selectedIndex,
    this.onBarTapped,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final hasAnyData = entries.any((e) => e.hasData);
    final maxValue = _maxValue(entries);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: colors.cardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            onBarTapped != null
                ? (selectedIndex != null
                    ? 'Showing: ${entries[selectedIndex!].label}  •  tap again to clear'
                    : 'Tap a bar to filter transactions')
                : '',
            style: TextStyle(fontSize: 11, color: colors.disabledText),
          ),
          const SizedBox(height: 10),
          _Legend(colors: colors),
          const SizedBox(height: 20),
          if (!hasAnyData)
            _EmptyChartState(message: emptyMessage, colors: colors)
          else
            SizedBox(
              height: 200,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(entries.length, (i) {
                  return Expanded(
                    child: GestureDetector(
                      onTap: onBarTapped == null
                          ? null
                          : () => onBarTapped!(i),
                      child: _BarGroup(
                        entry: entries[i],
                        maxValue: maxValue,
                        colors: colors,
                        currency: currency,
                        isSelected: selectedIndex == i,
                        isDeselected:
                            selectedIndex != null && selectedIndex != i,
                      ),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  static double _maxValue(List<BarChartEntry> entries) {
    double max = 0;
    for (final entry in entries) {
      if (entry.expense > max) max = entry.expense;
      if (entry.income > max) max = entry.income;
    }
    return max;
  }
}

class _Legend extends StatelessWidget {
  final AppColors colors;
  const _Legend({required this.colors});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _LegendDot(color: colors.expenseColor, label: 'Expense'),
        const SizedBox(width: 16),
        _LegendDot(color: colors.incomeColor, label: 'Income'),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, color: colors.disabledText)),
      ],
    );
  }
}

class _BarGroup extends StatelessWidget {
  final BarChartEntry entry;
  final double maxValue;
  final AppColors colors;
  final String currency;
  final bool isSelected;
  final bool isDeselected;

  const _BarGroup({
    required this.entry,
    required this.maxValue,
    required this.colors,
    required this.currency,
    required this.isSelected,
    required this.isDeselected,
  });

  static const double _maxBarHeight = 130;

  double _barHeight(double value) {
    if (value <= 0 || maxValue <= 0) return 0;
    return (value / maxValue) * _maxBarHeight;
  }

  @override
  Widget build(BuildContext context) {
    final expenseHeight = _barHeight(entry.expense);
    final incomeHeight = _barHeight(entry.income);
    final opacity = isDeselected ? 0.35 : 1.0;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: opacity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (entry.hasData)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                _topLabel(entry),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9,
                  color: isSelected ? colors.primary : colors.disabledText,
                  fontWeight:
                      isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            )
          else
            const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _Bar(
                height: expenseHeight,
                color: colors.expenseColor,
                backgroundColor: colors.barchartBG,
                isSelected: isSelected,
              ),
              const SizedBox(width: 4),
              _Bar(
                height: incomeHeight,
                color: colors.incomeColor,
                backgroundColor: colors.barchartBG,
                isSelected: isSelected,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            entry.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? colors.primary : colors.disabledText,
            ),
          ),
        ],
      ),
    );
  }

  String _topLabel(BarChartEntry entry) {
    final top = entry.expense >= entry.income ? entry.expense : entry.income;
    if (top >= 1000) return '$currency${(top / 1000).toStringAsFixed(1)}k';
    return '$currency${top.toStringAsFixed(0)}';
  }
}

class _Bar extends StatelessWidget {
  final double height;
  final Color color;
  final Color backgroundColor;
  final bool isSelected;

  const _Bar({
    required this.height,
    required this.color,
    required this.backgroundColor,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: isSelected ? 16 : 14,
      height: height > 0 ? height : 4,
      decoration: BoxDecoration(
        color: height > 0
            ? (isSelected ? color : color.withOpacity(0.75))
            : backgroundColor.withOpacity(0.4),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        boxShadow: isSelected && height > 0
            ? [BoxShadow(color: color.withOpacity(0.4), blurRadius: 6, offset: const Offset(0, 2))]
            : null,
      ),
    );
  }
}

class _EmptyChartState extends StatelessWidget {
  final String message;
  final AppColors colors;
  const _EmptyChartState({required this.message, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.barchartBG.withOpacity(colors.isDark ? 0.35 : 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart_rounded, size: 40, color: colors.disabledText),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: colors.disabledText),
          ),
        ],
      ),
    );
  }
}
