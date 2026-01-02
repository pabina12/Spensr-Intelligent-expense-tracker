import 'package:flutter/material.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportScreen> {
  int selectedTab = 0; // 0 = Spendings, 1 = Categories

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
                    'Transaction',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  _MonthlyDropdown(),
                ],
              ),

              const SizedBox(height: 16),

              /// Filter Chips
              Row(
                children: const [
                  _FilterChip(title: 'All', active: true),
                  _FilterChip(title: 'Expense'),
                  _FilterChip(title: 'Income'),
                ],
              ),

              const SizedBox(height: 20),

              /// Date Range
              const Text(
                'select an interval',
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
              const SizedBox(height: 8),

              Row(
                children: const [
                  _DateBox(title: 'Start Date', date: '18 Jun, 2025'),
                  SizedBox(width: 10),
                  Text('-', style: TextStyle(color: Colors.white70)),
                  SizedBox(width: 10),
                  _DateBox(title: 'End Date', date: '13 Jun, 2025'),
                ],
              ),

              const SizedBox(height: 24),

              /// Tabs
              Row(
                children: [
                  _TabButton(
                    title: 'Spendings',
                    active: selectedTab == 0,
                    onTap: () => setState(() => selectedTab = 0),
                  ),
                  _TabButton(
                    title: 'Categories',
                    active: selectedTab == 1,
                    onTap: () => setState(() => selectedTab = 1),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              /// Content
              Expanded(
                child:
                    selectedTab == 0
                        ? const _SpendingsList()
                        : const _CategoryReport(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class _MonthlyDropdown extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Monthly ⌄',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
    );
  }
}
class _FilterChip extends StatelessWidget {
  final String title;
  final bool active;

  const _FilterChip({required this.title, this.active = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color:
            active
                ? Colors.blueAccent.withOpacity(0.3)
                : Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        title,
        style: TextStyle(
          color: active ? Colors.blueAccent : Colors.white70,
          fontSize: 12,
        ),
      ),
    );
  }
}
class _DateBox extends StatelessWidget {
  final String title;
  final String date;

  const _DateBox({required this.title, required this.date});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.white60, fontSize: 11)),
            const SizedBox(height: 4),
            Text(date,
                style: const TextStyle(
                    color: Colors.white, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
class _TabButton extends StatelessWidget {
  final String title;
  final bool active;
  final VoidCallback onTap;

  const _TabButton({
    required this.title,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: active ? Colors.white : Colors.white60,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 2,
              color: active ? Colors.blueAccent : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }
}
class _SpendingsList extends StatelessWidget {
  const _SpendingsList();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        _TransactionTile(
          icon: Icons.school,
          title: 'Education',
          subtitle: 'Studies',
          amount: '-\$298.89',
          red: true,
        ),
        _TransactionTile(
          icon: Icons.fastfood,
          title: 'Food',
          subtitle: 'momo and pizza',
          amount: '-\$87.89',
        ),
        _TransactionTile(
          icon: Icons.work,
          title: 'Work',
          subtitle: 'office',
          amount: '-\$64.90',
        ),
      ],
    );
  }
}
class _TransactionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String amount;
  final bool red;

  const _TransactionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amount,
    this.red = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.white.withOpacity(0.1),
        child: Icon(icon, color: Colors.white),
      ),
      title:
          Text(title, style: const TextStyle(color: Colors.white)),
      subtitle:
          Text(subtitle, style: const TextStyle(color: Colors.white60)),
      trailing: Text(
        amount,
        style: TextStyle(
          color: red ? Colors.redAccent : Colors.greenAccent,
        ),
      ),
    );
  }
}
class _CategoryReport extends StatelessWidget {
  const _CategoryReport();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        /// Labels
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              _CategoryRow('Educational Fees', '56%', Colors.green),
              _CategoryRow('Food', '23.09%', Colors.blue),
              _CategoryRow('Work', '12.98%', Colors.purple),
              _CategoryRow('Others', '10.12%', Colors.orange),
            ],
          ),
        ),

        /// Donut Placeholder
        Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(width: 18, color: Colors.blueAccent),
          ),
        ),
      ],
    );
  }
}
class _CategoryRow extends StatelessWidget {
  final String title;
  final String percent;
  final Color color;

  const _CategoryRow(this.title, this.percent, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(radius: 6, backgroundColor: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title,
                style: const TextStyle(color: Colors.white)),
          ),
          Text(percent,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
