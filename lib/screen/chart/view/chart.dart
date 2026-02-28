import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/theme/app_theme_manager.dart';

class ChartView extends StatefulWidget {
  const ChartView({super.key});

  @override
  State<ChartView> createState() => _ChartViewState();
}

class _ChartViewState extends State<ChartView> {
  bool showPie = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<GetTransactionViewModel>(context, listen: false).getSyncedTransactions();
    });
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'food':       return Colors.orangeAccent;
      case 'travel':     return Colors.blueAccent;
      case 'work':       return Colors.purpleAccent;
      case 'education':  return Colors.tealAccent;
      case 'shopping':   return Colors.pinkAccent;
      case 'health':     return Colors.redAccent;
      default:           return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeManager = context.watch<AppThemeManager>();
    final isDark       = themeManager.isDark;

    final bgColor       = isDark ? const Color(0xFF07132E) : const Color(0xFFF0F4FF);
    final headerColor   = isDark ? Colors.white : const Color(0xFF1A1D23);
    final subColor      = isDark ? Colors.white60 : Colors.black45;
    final cardColor     = isDark ? Colors.white.withOpacity(0.05) : Colors.white;
    final cardShadow    = isDark ? <BoxShadow>[] : [const BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2))];
    final emptyColor    = isDark ? Colors.white60 : Colors.black45;
    final toggleBG      = isDark ? Colors.white.withOpacity(0.9) : const Color(0xFF6366F1);
    final toggleText    = isDark ? Colors.black : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Consumer<GetTransactionViewModel>(
          builder: (context, viewModel, child) {
            double totalIncome  = 0;
            double totalExpense = 0;
            Map<String, double> categoryMap = {};

            for (var t in viewModel.transactions) {
              final amount = t.amount ?? 0.0;
              if (t.isIncome ?? false) {
                totalIncome += amount;
              } else {
                totalExpense += amount;
                String cat = t.category ?? "Other";
                categoryMap[cat] = (categoryMap[cat] ?? 0) + amount;
              }
            }

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header ──────────────────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Chart',
                        style: TextStyle(
                          color: headerColor,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      _MonthlyDropdown(
                        onToggle: () => setState(() => showPie = !showPie),
                        bgColor: toggleBG,
                        textColor: toggleText,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ── Chart ────────────────────────────────────────────────────
                  SizedBox(
                    height: 220,
                    child: viewModel.isBusy
                        ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
                        : viewModel.transactions.isEmpty
                            ? Center(child: Text("No data available", style: TextStyle(color: emptyColor)))
                            : showPie
                                ? _PieChart(categoryMap: categoryMap, colorResolver: _getCategoryColor)
                                : const _BarChart(),
                  ),

                  const SizedBox(height: 20),

                  // ── Totals ───────────────────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _TotalText(
                        label: 'Total Income',
                        amount: 'Rs. ${totalIncome.toStringAsFixed(2)}',
                        color: Colors.greenAccent,
                        labelColor: subColor,
                      ),
                      _TotalText(
                        label: 'Total Expense',
                        amount: 'Rs. ${totalExpense.toStringAsFixed(2)}',
                        color: Colors.redAccent,
                        labelColor: subColor,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ── Categories header ────────────────────────────────────────
                  Text(
                    'TOP CATEGORIES',
                    style: TextStyle(color: subColor, fontSize: 12, letterSpacing: 1.2),
                  ),

                  const SizedBox(height: 12),

                  // ── Category list ────────────────────────────────────────────
                  Expanded(
                    child: categoryMap.isEmpty
                        ? Center(child: Text("No expenses recorded", style: TextStyle(color: emptyColor)))
                        : ListView(
                            children: categoryMap.entries.map((entry) {
                              return _CategoryItem(
                                title:      entry.key,
                                amount:     'Rs. ${entry.value.toStringAsFixed(2)}',
                                icon:       Icons.pie_chart_outline,
                                color:      _getCategoryColor(entry.key),
                                cardColor:  cardColor,
                                cardShadow: cardShadow,
                                textColor:  headerColor,
                                subColor:   subColor,
                              );
                            }).toList(),
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ── Pie Chart ─────────────────────────────────────────────────────────────────
class _PieChart extends StatelessWidget {
  final Map<String, double> categoryMap;
  final Color Function(String) colorResolver;

  const _PieChart({required this.categoryMap, required this.colorResolver});

  @override
  Widget build(BuildContext context) {
    if (categoryMap.isEmpty) {
      return PieChart(PieChartData(sections: [
        PieChartSectionData(color: Colors.white10, value: 1, title: "No Data"),
      ]));
    }

    return PieChart(
      PieChartData(
        centerSpaceRadius: 45,
        sectionsSpace: 4,
        sections: categoryMap.entries.map((entry) {
          return PieChartSectionData(
            value: entry.value,
            color: colorResolver(entry.key),
            title: entry.key,
            radius: 70,
            titleStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              shadows: [Shadow(color: Colors.black45, blurRadius: 2)],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Bar Chart ─────────────────────────────────────────────────────────────────
class _BarChart extends StatelessWidget {
  const _BarChart();

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppThemeManager>().isDark;
    final labelColor = isDark ? Colors.white60 : Colors.black45;

    return BarChart(
      BarChartData(
        barGroups: List.generate(7, (index) {
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(toY: (index + 1) * 300, color: Colors.greenAccent, width: 8),
              BarChartRodData(toY: (index + 1) * 200, color: Colors.redAccent,   width: 8),
            ],
          );
        }),
        gridData:   const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles:  AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 35,
              getTitlesWidget: (value, meta) => Text(
                '${value.toInt()}',
                style: const TextStyle(color: Colors.white60, fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                const days = ['1 Jul', '5 Jul', '10 Jul', '15 Jul', '20 Jul', '25 Jul', '30 Jul'];
                if (value.toInt() >= days.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(days[value.toInt()], style: TextStyle(color: labelColor, fontSize: 10)),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ── Monthly Toggle Button ─────────────────────────────────────────────────────
class _MonthlyDropdown extends StatelessWidget {
  final VoidCallback onToggle;
  final Color bgColor;
  final Color textColor;

  const _MonthlyDropdown({
    required this.onToggle,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Text(
              'Monthly',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textColor),
            ),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down, size: 16, color: textColor),
          ],
        ),
      ),
    );
  }
}

// ── Total Text ────────────────────────────────────────────────────────────────
class _TotalText extends StatelessWidget {
  final String label;
  final String amount;
  final Color  color;
  final Color  labelColor;

  const _TotalText({
    required this.label,
    required this.amount,
    required this.color,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: labelColor, fontSize: 12)),
        const SizedBox(height: 4),
        Text(amount, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
      ],
    );
  }
}

// ── Category Item ─────────────────────────────────────────────────────────────
class _CategoryItem extends StatelessWidget {
  final String         title;
  final String         amount;
  final IconData       icon;
  final Color          color;
  final Color          cardColor;
  final List<BoxShadow> cardShadow;
  final Color          textColor;
  final Color          subColor;

  const _CategoryItem({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
    required this.cardColor,
    required this.cardShadow,
    required this.textColor,
    required this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: cardShadow,
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            amount,
            style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(width: 8),
          Icon(Icons.arrow_forward_ios, color: subColor, size: 12),
        ],
      ),
    );
  }
}