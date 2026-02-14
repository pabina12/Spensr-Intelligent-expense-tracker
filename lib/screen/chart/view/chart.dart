import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';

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

  // Helper to assign colors to categories dynamically
  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'food': return Colors.orangeAccent;
      case 'travel': return Colors.blueAccent;
      case 'work': return Colors.purpleAccent;
      case 'education': return Colors.tealAccent;
      case 'shopping': return Colors.pinkAccent;
      case 'health': return Colors.redAccent;
      default: return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07132E),
      body: SafeArea(
        child: Consumer<GetTransactionViewModel>(
          builder: (context, viewModel, child) {
            // 1. Calculations
            double totalIncome = 0;
            double totalExpense = 0;
            Map<String, double> categoryMap = {};

            for (var t in viewModel.transactions) {
              final amount = t.amount ?? 0.0;
              if (t.isIncome ?? false) {
                totalIncome += amount;
              } else {
                totalExpense += amount;
                // Group by category for the chart
                String cat = t.category ?? "Other";
                categoryMap[cat] = (categoryMap[cat] ?? 0) + amount;
              }
            }

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Chart',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      _MonthlyDropdown(
                        onToggle: () => setState(() => showPie = !showPie),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  /// Dynamic Chart Section
                  SizedBox(
                    height: 220,
                    child: viewModel.isBusy 
                        ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
                        : viewModel.transactions.isEmpty
                            ? const Center(child: Text("No data available", style: TextStyle(color: Colors.white60)))
                            : showPie 
                                ? _PieChart(categoryMap: categoryMap, colorResolver: _getCategoryColor) 
                                : const _BarChart(),
                  ),

                  const SizedBox(height: 20),

                  /// Dynamic Totals
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _TotalText(
                        label: 'Total Income',
                        amount: 'Rs. ${totalIncome.toStringAsFixed(2)}',
                        color: Colors.greenAccent,
                      ),
                      _TotalText(
                        label: 'Total Expense',
                        amount: 'Rs. ${totalExpense.toStringAsFixed(2)}',
                        color: Colors.redAccent,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  /// Categories Header
                  const Text(
                    'TOP CATEGORIES',
                    style: TextStyle(color: Colors.white60, fontSize: 12, letterSpacing: 1.2),
                  ),

                  const SizedBox(height: 12),

                  /// Dynamic List of Categories
                  Expanded(
                    child: categoryMap.isEmpty 
                    ? const Center(child: Text("No expenses recorded", style: TextStyle(color: Colors.white30)))
                    : ListView(
                        children: categoryMap.entries.map((entry) {
                          return _CategoryItem(
                            entry.key,
                            'Rs. ${entry.value.toStringAsFixed(2)}',
                            Icons.pie_chart_outline,
                            _getCategoryColor(entry.key),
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

class _PieChart extends StatelessWidget {
  final Map<String, double> categoryMap;
  final Color Function(String) colorResolver;
  
  const _PieChart({required this.categoryMap, required this.colorResolver});

  @override
  Widget build(BuildContext context) {
    // If no data, show a placeholder circle
    if (categoryMap.isEmpty) {
      return PieChart(PieChartData(sections: [PieChartSectionData(color: Colors.white10, value: 1, title: "No Data")]));
    }

    return PieChart(
      PieChartData(
        centerSpaceRadius: 45,
        sectionsSpace: 4,
        sections: categoryMap.entries.map((entry) {
          return PieChartSectionData(
            value: entry.value,
            color: colorResolver(entry.key),
            title: entry.key, // You could also calculate percentage here
            radius: 70,
            titleStyle: const TextStyle(
              color: Colors.white, 
              fontWeight: FontWeight.bold, 
              fontSize: 12,
              shadows: [Shadow(color: Colors.black45, blurRadius: 2)]
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart();

  @override
  Widget build(BuildContext context) {
    // Note: To make BarChart dynamic by category, you would group by Date or Category here.
    // This maintains your existing 7-day style.
    return BarChart(
      BarChartData(
        barGroups: List.generate(7, (index) {
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: (index + 1) * 300,
                color: Colors.greenAccent,
                width: 8,
              ),
              BarChartRodData(
                toY: (index + 1) * 200,
                color: Colors.redAccent,
                width: 8,
              ),
            ],
          );
        }),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 35),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                const days = ['1 Jul', '5 Jul', '10 Jul', '15 Jul', '20 Jul', '25 Jul', '30 Jul'];
                if (value.toInt() >= days.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    days[value.toInt()],
                    style: const TextStyle(color: Colors.white60, fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthlyDropdown extends StatelessWidget {
  final VoidCallback onToggle;
  const _MonthlyDropdown({required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: const [
            Text(
              'Monthly',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black),
            ),
            SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.black),
          ],
        ),
      ),
    );
  }
}

class _TotalText extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;
  const _TotalText({required this.label, required this.amount, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          amount,
          style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ],
    );
  }
}

class _CategoryItem extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;
  final Color color;

  const _CategoryItem(this.title, this.amount, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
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
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            amount,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 12),
        ],
      ),
    );
  }
}