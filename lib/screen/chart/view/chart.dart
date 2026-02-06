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
    // Fetch fresh data when page opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<GetTransactionViewModel>(context, listen: false).getSyncedTransactions();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07132E),
      body: SafeArea(
        child: Consumer<GetTransactionViewModel>(
          builder: (context, viewModel, child) {
            // 1. Calculate Totals with null safety
            double totalIncome = 0;
            double totalExpense = 0;

            for (var t in viewModel.transactions) {
              final amount = t.amount ?? 0.0;
              if (t.isIncome ?? false) {
                totalIncome += amount;
              } else {
                totalExpense += amount;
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

                  const SizedBox(height: 12),

                  /// Legend
                  Row(
                    children: const [
                      _LegendDot(color: Colors.redAccent, text: 'Expense'),
                      SizedBox(width: 16),
                      _LegendDot(color: Colors.greenAccent, text: 'Income'),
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
                                ? _PieChart(income: totalIncome, expense: totalExpense) 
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

                  /// Recent Activities Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text(
                        'RECENT ACTIVITY',
                        style: TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                      Text(
                        'SHOW ALL',
                        style: TextStyle(color: Colors.blueAccent, fontSize: 12),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  /// Dynamic List of Transactions
                  Expanded(
                    child: viewModel.transactions.isEmpty 
                    ? const Center(child: Text("Start adding transactions!", style: TextStyle(color: Colors.white30)))
                    : ListView.builder(
                        itemCount: viewModel.transactions.length > 5 ? 5 : viewModel.transactions.length,
                        itemBuilder: (context, index) {
                          final t = viewModel.transactions[index];
                          return _CategoryItem(
                            t.title ?? "Transaction",
                            'Rs. ${(t.amount ?? 0.0).toStringAsFixed(2)}',
                            (t.isIncome ?? false) ? Icons.arrow_upward : Icons.arrow_downward,
                            (t.isIncome ?? false) ? Colors.greenAccent : Colors.redAccent,
                          );
                        },
                      ),
                  ),

                  const SizedBox(height: 8),
                  const Center(
                    child: Text(
                      'SCROLL FOR MORE',
                      style: TextStyle(color: Colors.white24, fontSize: 10),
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
  final double income;
  final double expense;
  const _PieChart({required this.income, required this.expense});

  @override
  Widget build(BuildContext context) {
    double total = income + expense;
    double incomePercent = total == 0 ? 0 : (income / total) * 100;
    double expensePercent = total == 0 ? 0 : (expense / total) * 100;

    return PieChart(
      PieChartData(
        centerSpaceRadius: 40,
        sectionsSpace: 3,
        sections: [
          PieChartSectionData(
            value: expense == 0 && income == 0 ? 1 : expense,
            color: Colors.redAccent,
            title: '${expensePercent.toStringAsFixed(0)}%',
            radius: 80,
            titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          PieChartSectionData(
            value: income,
            color: Colors.greenAccent,
            title: '${incomePercent.toStringAsFixed(0)}%',
            radius: 80,
            titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart();

  @override
  Widget build(BuildContext context) {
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
                toY: (index + 1) * -200,
                color: Colors.redAccent,
                width: 8,
              ),
            ],
          );
        }),
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 30),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                const days = ['1 Jul', '5 Jul', '10 Jul', '15 Jul', '20 Jul', '25 Jul', '30 Jul'];
                if (value.toInt() >= days.length) return const Text('');
                return Text(
                  days[value.toInt()],
                  style: const TextStyle(color: Colors.white60, fontSize: 10),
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
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'Toggle View ⌄',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String text;
  const _LegendDot({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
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
          style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 16),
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
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        // Updated to use withValues as per Flutter 3.22+ standards
        backgroundColor: color.withValues(alpha: 0.1),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      ),
      trailing: Text(
        amount,
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }
}