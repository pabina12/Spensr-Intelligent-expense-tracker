import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/theme/app_theme_manager.dart';

class TransactionReportView extends StatefulWidget {
  const TransactionReportView({super.key});

  @override
  State<TransactionReportView> createState() => _TransactionReportViewState();
}

class _TransactionReportViewState extends State<TransactionReportView>
    with SingleTickerProviderStateMixin {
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
      case 'food':      return const Color(0xFF1E88E5);
      case 'work':      return const Color(0xFF5E35B1);
      default:          return const Color(0xFFFB8C00);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppThemeManager>().isDark;

    final bgColor       = isDark ? const Color(0xFF07132E) : const Color(0xFFF0F4FF);
    final headerColor   = isDark ? Colors.white           : const Color(0xFF1A1D23);
    final subColor      = isDark ? Colors.white60         : Colors.black45;
    final cardColor     = isDark ? const Color(0xFF131C32): Colors.white;
    final filterUnselBG = isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05);
    final filterUnselText = isDark ? Colors.white38 : Colors.black38;
    final tabDivider    = isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.1);
    final emptyColor    = isDark ? Colors.white24 : Colors.black26;
    final monthlyBG     = isDark ? Colors.white   : const Color(0xFF6366F1);
    final monthlyText   = isDark ? Colors.black   : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Consumer<GetTransactionViewModel>(
          builder: (context, viewModel, child) {
            Map<String, double> categoryData = {};
            double totalExpense = 0;

            for (var t in viewModel.transactions) {
              final amount   = t.amount   ?? 0.0;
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

                  // ── Header ─────────────────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Transaction',
                        style: TextStyle(
                          color: headerColor,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      _buildMonthlyButton(monthlyBG, monthlyText),
                    ],
                  ),

                  const SizedBox(height: 15),
                  _buildTypeFilters(filterUnselBG, filterUnselText),
                  const SizedBox(height: 20),

                  Text(
                    'select an interval',
                    style: TextStyle(color: subColor, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  _buildDatePickerRow(cardColor, headerColor, subColor),
                  const SizedBox(height: 20),

                  // ── TabBar ─────────────────────────────────────────────────
                  Container(
                    height: 45,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: tabDivider, width: 1),
                      ),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicatorColor: const Color(0xFF00D1FF),
                      indicatorWeight: 3,
                      dividerColor: Colors.transparent,
                      labelColor: headerColor,
                      unselectedLabelColor: subColor,
                      tabs: const [Tab(text: 'Spendings'), Tab(text: 'Categories')],
                    ),
                  ),

                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildSpendingList(viewModel, headerColor, subColor, emptyColor),
                        _buildCategoryChart(categoryData, totalExpense, headerColor, subColor),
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

  // ── Spending List ───────────────────────────────────────────────────────────
  Widget _buildSpendingList(
    GetTransactionViewModel viewModel,
    Color textColor,
    Color subColor,
    Color emptyColor,
  ) {
    if (viewModel.transactions.isEmpty) {
      return Center(
        child: Text("No transactions", style: TextStyle(color: emptyColor)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 15),
      itemCount: viewModel.transactions.length,
      itemBuilder: (context, index) {
        final t        = viewModel.transactions[index];
        final isIncome = t.isIncome ?? false;
        final color    = _getCategoryColor(t.category ?? "");

        return Padding(
          padding: const EdgeInsets.only(bottom: 15),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.school, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.category ?? "General",
                      style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      t.title ?? "",
                      style: TextStyle(color: subColor, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Text(
                "${isIncome ? '+' : '-'}\$${(t.amount ?? 0.0).toStringAsFixed(2)}",
                style: TextStyle(
                  color: isIncome ? Colors.greenAccent : Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Category Chart ──────────────────────────────────────────────────────────
  Widget _buildCategoryChart(
    Map<String, double> data,
    double total,
    Color textColor,
    Color subColor,
  ) {
    return Row(
      children: [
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
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _getCategoryColor(e.key),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "${e.key} Fees",
                          style: TextStyle(color: subColor, fontSize: 11),
                        ),
                        Text(
                          "${percent.toStringAsFixed(2)}%",
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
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

  // ── Type Filters ────────────────────────────────────────────────────────────
  Widget _buildTypeFilters(Color unselBG, Color unselText) {
    return Row(
      children: ["All", "Expense", "Income"].map((type) {
        final isSelected = selectedFilter == type;
        return GestureDetector(
          onTap: () => setState(() => selectedFilter = type),
          child: Container(
            margin: const EdgeInsets.only(right: 10),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF1E88E5).withValues(alpha: 0.2)
                  : unselBG,
              borderRadius: BorderRadius.circular(20),
              border: isSelected
                  ? Border.all(color: const Color(0xFF1E88E5))
                  : null,
            ),
            child: Text(
              type,
              style: TextStyle(
                color: isSelected ? Colors.blueAccent : unselText,
                fontSize: 12,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Date Picker Row ─────────────────────────────────────────────────────────
  Widget _buildDatePickerRow(Color cardColor, Color textColor, Color subColor) {
    return Row(
      children: [
        _buildDateBox("Start Date", "18 Jun, 2025", cardColor, textColor, subColor),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text("-", style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
        ),
        _buildDateBox("End Date", "13 Jun, 2025", cardColor, textColor, subColor),
      ],
    );
  }

  Widget _buildDateBox(
    String label,
    String date,
    Color cardColor,
    Color textColor,
    Color subColor,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(10),
          boxShadow: cardColor == Colors.white
              ? [const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: subColor, fontSize: 9)),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  date,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Icon(Icons.calendar_month, color: subColor, size: 14),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Monthly Button ──────────────────────────────────────────────────────────
  Widget _buildMonthlyButton(Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Text(
            'Monthly',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: textColor),
          ),
          Icon(Icons.keyboard_arrow_down, size: 16, color: textColor),
        ],
      ),
    );
  }
}