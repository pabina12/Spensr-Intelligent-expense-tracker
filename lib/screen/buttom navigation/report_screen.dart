import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';

class TransactionReportView extends StatefulWidget {
  const TransactionReportView({super.key});

  @override
  State<TransactionReportView> createState() => _TransactionReportViewState();
}

class _TransactionReportViewState extends State<TransactionReportView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String selectedFilter = "All";

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'education': return const Color(0xFF43A047);
      case 'food': return const Color(0xFF1E88E5);
      case 'work': return const Color(0xFF5E35B1);
      default: return const Color(0xFFFB8C00);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07132E),
      body: SafeArea(
        child: Consumer<GetTransactionViewModel>(
          builder: (context, viewModel, child) {
            // Null-safe calculations
            Map<String, double> categoryData = {};
            double totalExpense = 0;

            for (var t in viewModel.transactions) {
              final amount = t.amount ?? 0.0;
              final isIncome = t.isIncome ?? false;
              
              if (!isIncome) {
                totalExpense += amount;
                String cat = t.category ?? 'Other';
                categoryData[cat] = (categoryData[cat] ?? 0.0) + amount;
              }
            }

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Transaction', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                      _buildMonthlyButton(),
                    ],
                  ),
                  const SizedBox(height: 15),
                  _buildTypeFilters(),
                  const SizedBox(height: 20),
                  const Text('select an interval', style: TextStyle(color: Colors.white60, fontSize: 13)),
                  const SizedBox(height: 10),
                  _buildDatePickerRow(),
                  const SizedBox(height: 20),
                  
                  // Custom Styled TabBar
                  Container(
                    height: 45,
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1), width: 1))
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicatorColor: const Color(0xFF00D1FF),
                      indicatorWeight: 3,
                      dividerColor: Colors.transparent,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.white38,
                      tabs: const [Tab(text: 'Spendings'), Tab(text: 'Categories')],
                    ),
                  ),
                  
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildSpendingList(viewModel),
                        _buildCategoryChart(categoryData, totalExpense),
                      ],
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

  Widget _buildSpendingList(GetTransactionViewModel viewModel) {
    if (viewModel.transactions.isEmpty) return const Center(child: Text("No transactions", style: TextStyle(color: Colors.white24)));
    
    return ListView.builder(
      padding: const EdgeInsets.only(top: 15),
      itemCount: viewModel.transactions.length,
      itemBuilder: (context, index) {
        final t = viewModel.transactions[index];
        final isIncome = t.isIncome ?? false;
        final color = _getCategoryColor(t.category ?? "");

        return Padding(
          padding: const EdgeInsets.only(bottom: 15),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.school, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.category ?? "General", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    Text(t.title ?? "", style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  ],
                ),
              ),
              Text(
                "${isIncome ? '+' : '-'}\$${(t.amount ?? 0.0).toStringAsFixed(2)}",
                style: TextStyle(color: isIncome ? Colors.greenAccent : Colors.redAccent, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryChart(Map<String, double> data, double total) {
    return Row(
      children: [
        // Percentage Labels
        Expanded(
          flex: 4,
          child: ListView(
            padding: const EdgeInsets.only(top: 20),
            children: data.entries.map((e) {
              double percent = total == 0 ? 0 : (e.value / total) * 100;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: _getCategoryColor(e.key), shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("${e.key} Fees", style: const TextStyle(color: Colors.white60, fontSize: 11)),
                        Text("${percent.toStringAsFixed(2)}%", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    )
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        // Donut Chart
        Expanded(
          flex: 4,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 40,
              sectionsSpace: 0,
              sections: data.entries.map((e) {
                return PieChartSectionData(
                  color: _getCategoryColor(e.key),
                  value: e.value,
                  radius: 20,
                  showTitle: false,
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  // UI Helpers (Buttons, Filters, Dates)
  Widget _buildTypeFilters() {
    return Row(
      children: ["All", "Expense", "Income"].map((type) {
        bool isSelected = selectedFilter == type;
        return GestureDetector(
          onTap: () => setState(() => selectedFilter = type),
          child: Container(
            margin: const EdgeInsets.only(right: 10),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF1E88E5).withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(20),
              border: isSelected ? Border.all(color: const Color(0xFF1E88E5)) : null,
            ),
            child: Text(type, style: TextStyle(color: isSelected ? Colors.blueAccent : Colors.white38, fontSize: 12)),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDatePickerRow() {
    return Row(
      children: [
        _buildDateBox("Start Date", "18 Jun, 2025"),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text("-", style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold))),
        _buildDateBox("End Date", "13 Jun, 2025"),
      ],
    );
  }

  Widget _buildDateBox(String label, String date) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFF131C32), borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white30, fontSize: 9)),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(date, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
                const Icon(Icons.calendar_month, color: Colors.white24, size: 14),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyButton() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: const Row(
        children: [
          Text('Monthly', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black)),
          Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.black),
        ],
      ),
    );
  }
}