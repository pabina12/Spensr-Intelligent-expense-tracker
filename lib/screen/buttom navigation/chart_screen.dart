import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class ChartScreen extends StatefulWidget {
  const ChartScreen({super.key});

  @override
  State<ChartScreen> createState() => _ChartViewState();
}

class _ChartViewState extends State<ChartScreen> {
  bool showPie = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07132E),
      body: SafeArea(
        child: Padding(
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

              /// Chart
              SizedBox(
                height: 220,
                child: showPie ? const _PieChart() : const _BarChart(),
              ),

              const SizedBox(height: 20),

              /// Totals
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  _TotalText(
                    label: 'Total Income',
                    amount: '\$2992.00',
                    color: Colors.greenAccent,
                  ),
                  _TotalText(
                    label: 'Total Expense',
                    amount: '\$2992.00',
                    color: Colors.redAccent,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              /// Categories
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text(
                    'TOP CATEGORIES',
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  Text(
                    'SHOW CATEGORIES',
                    style: TextStyle(color: Colors.blueAccent, fontSize: 12),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              const _CategoryItem('Food', '\$238.00', Icons.fastfood),
              const _CategoryItem('Travel', '\$138.00', Icons.flight),
              const _CategoryItem('Work', '\$38.00', Icons.work),
              const _CategoryItem('Education', '\$8.00', Icons.school),

              const Spacer(),

              const Center(
                child: Text(
                  'SHOW MORE',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class _PieChart extends StatelessWidget {
  const _PieChart();

  @override
  Widget build(BuildContext context) {
    return PieChart(
      PieChartData(
        centerSpaceRadius: 40,
        sectionsSpace: 2,
        sections: [
          PieChartSectionData(
            value: 65,
            color: Colors.redAccent,
            title: '65%',
            radius: 80,
            titleStyle: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          PieChartSectionData(
            value: 35,
            color: Colors.greenAccent,
            title: '35%',
            radius: 80,
            titleStyle: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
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
        gridData: FlGridData(show: true),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                const days = ['1 Jul', '5 Jul', '10 Jul', '15 Jul', '20 Jul', '25 Jul', '30 Jul'];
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
          'Monthly ⌄',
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
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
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
        Text(amount, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
class _CategoryItem extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;

  const _CategoryItem(this.title, this.amount, this.icon);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.white.withOpacity(0.1),
        child: Icon(icon, color: Colors.white),
      ),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      trailing: Text(amount, style: const TextStyle(color: Colors.white70)),
    );
  }
}
