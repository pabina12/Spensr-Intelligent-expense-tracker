import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/services/transaction_service.dart';
import 'package:intl/intl.dart';

class WeeklyView extends StatelessWidget {
  const WeeklyView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final transactionService = Provider.of<TransactionService>(context);
    
    // Get current week range (Monday to Sunday)
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekEnd = weekStart.add(const Duration(days: 6));
    
    // Filter transactions for this specific week
    final weeklyTransactions = transactionService.getTransactionsForDateRange(
      DateTime(weekStart.year, weekStart.month, weekStart.day),
      DateTime(weekEnd.year, weekEnd.month, weekEnd.day, 23, 59, 59),
    );
    
    final weeklyExpense = weeklyTransactions
        .where((tx) => !(tx.isIncome ?? false))
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
    
    final weeklyIncome = weeklyTransactions
        .where((tx) => tx.isIncome ?? false)
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
    
    final weeklyChartData = _generateWeeklyChartData(transactionService);
    
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Row (Income/Expense)
          Row(
            children: [
              Expanded(child: _buildSummaryCard("Expense", weeklyExpense, Colors.red, colors)),
              const SizedBox(width: 12),
              Expanded(child: _buildSummaryCard("Income", weeklyIncome, Colors.green, colors)),
            ],
          ),

          const SizedBox(height: 20),

          // Net Total Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.containerBG,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Total Balance this Week", style: TextStyle(fontSize: 14, color: colors.disabledText)),
                const SizedBox(height: 8),
                Text(
                  "\$${(weeklyIncome - weeklyExpense).toStringAsFixed(2)}",
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: (weeklyIncome - weeklyExpense) >= 0 ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Weekly Chart Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.containerBG,
              borderRadius: BorderRadius.circular(16),
            ),
            child: _buildWeeklyChart(weeklyChartData, colors),
          ),

          const SizedBox(height: 24),

          // Activity Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Recent Activity", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: colors.primaryText)),
              Text("${weeklyTransactions.length} items", style: TextStyle(fontSize: 14, color: colors.disabledText)),
            ],
          ),

          const SizedBox(height: 16),

          // List of Transactions
          if (transactionService.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (weeklyTransactions.isEmpty)
            _buildEmptyState(colors)
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: weeklyTransactions.length > 10 ? 10 : weeklyTransactions.length,
              itemBuilder: (context, index) {
                return _buildTransactionItem(weeklyTransactions[index], colors);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, double amount, Color amountColor, AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: colors.containerBG, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 12, color: colors.disabledText)),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(
              "\$${amount.toStringAsFixed(2)}",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: amountColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(Map<String, double> chartData, AppColors colors) {
    // Determine the highest value to scale bars correctly
    final maxVal = chartData.values.fold(0.0, (max, v) => v > max ? v : max);
    final displayMax = maxVal == 0 ? 100.0 : maxVal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Spending Trend", style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        SizedBox(
          height: 150,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: chartData.entries.map((entry) {
              final barHeight = (entry.value / displayMax) * 100;
              return Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text("\$${entry.value.toInt()}", style: TextStyle(fontSize: 10, color: colors.disabledText)),
                  const SizedBox(height: 4),
                  Container(
                    width: 20,
                    height: barHeight.clamp(4.0, 100.0), // Ensure bar is visible even if small
                    decoration: BoxDecoration(
                      color: entry.value > 0 ? colors.primary : colors.disabledText.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(entry.key, style: TextStyle(fontSize: 12, color: colors.disabledText)),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
  Widget _buildTransactionItem(dynamic tx, AppColors colors) {
    final isIncome = tx.isIncome ?? false;
    final color = isIncome ? Colors.green : Colors.red;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: colors.containerBG, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.1),
            child: Icon(isIncome ? Icons.south_west : Icons.north_east, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx.title ?? 'Unknown', style: TextStyle(fontWeight: FontWeight.w500, color: colors.primaryText)),
                Text(tx.category ?? 'General', style: TextStyle(fontSize: 12, color: colors.disabledText)),
              ],
            ),
          ),
          Text(
            "${isIncome ? '+' : '-'}\$${tx.amount?.toStringAsFixed(2)}",
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(AppColors colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Text("No transactions recorded this week.", style: TextStyle(color: colors.disabledText)),
      ),
    );
  }

  Map<String, double> _generateWeeklyChartData(TransactionService service) {
    final now = DateTime.now();
    final chartData = <String, double>{};
    // Ensure we show the last 7 days leading up to today
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dayTransactions = service.getTransactionsForDay(DateTime(date.year, date.month, date.day));
      final dayExpense = dayTransactions
          .where((tx) => !(tx.isIncome ?? false))
          .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
      chartData[DateFormat('EEE').format(date)] = dayExpense;
    }
    return chartData;
  }
}