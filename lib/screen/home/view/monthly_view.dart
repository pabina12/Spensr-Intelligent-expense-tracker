import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/screen/home/viewmodel/home_viewmodel.dart';
import 'package:spensr/services/transaction_service.dart';
import 'package:intl/intl.dart';

class MonthlyView extends StatelessWidget {
  const MonthlyView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    
    // Using listen: false for initial calls to avoid unnecessary rebuilds 
    // if the data is fetched once. 
    final homeViewModel = Provider.of<HomeViewModel>(context);
    final transactionService = Provider.of<TransactionService>(context);
    
    final monthlyExpense = homeViewModel.getMonthlyExpense(context);
    final monthlyIncome = homeViewModel.getMonthlyIncome(context);
    final monthlyTransactions = homeViewModel.getMonthlyTransactions(context);
    final monthlyChartData = homeViewModel.getMonthlyChartData(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Month Navigation
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.containerBG,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back_ios, color: colors.primaryText, size: 20),
                  onPressed: () => homeViewModel.changeMonth(-1),
                ),
                Column(
                  children: [
                    Text(
                      '${homeViewModel.getMonthName()} ${homeViewModel.selectedDate.year}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Total: \$${(monthlyIncome - monthlyExpense).toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: colors.disabledText,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(Icons.arrow_forward_ios, color: colors.primaryText, size: 20),
                  onPressed: homeViewModel.selectedDate.month < DateTime.now().month
                      ? () => homeViewModel.changeMonth(1)
                      : null,
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Monthly Summary Cards
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.containerBG,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Expense",
                        style: TextStyle(
                          fontSize: 14,
                          color: colors.disabledText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "-\$${monthlyExpense.toStringAsFixed(2)}",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.containerBG,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Income",
                        style: TextStyle(
                          fontSize: 14,
                          color: colors.disabledText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "+\$${monthlyIncome.toStringAsFixed(2)}",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Monthly Chart Container
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.containerBG,
              borderRadius: BorderRadius.circular(16),
            ),
            child: _buildMonthlyChart(monthlyChartData, colors),
          ),
          
          const SizedBox(height: 24),

          // Recent Transactions Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'This Month',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
              if (monthlyTransactions.isNotEmpty)
                Text(
                  "${monthlyTransactions.length} transactions",
                  style: TextStyle(
                    fontSize: 14,
                    color: colors.disabledText,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Monthly transactions list
          Consumer<TransactionService>(
            builder: (context, service, child) {
              if (service.isLoading) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: CircularProgressIndicator(color: colors.primary),
                  ),
                );
              }
              
              if (monthlyTransactions.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long, size: 60, color: colors.disabledText),
                      const SizedBox(height: 16),
                      Text(
                        "No transactions this month",
                        style: TextStyle(
                          fontSize: 16,
                          color: colors.disabledText,
                        ),
                      ),
                    ],
                  ),
                );
              }
              
              return Column(
                children: monthlyTransactions.take(10).map((transaction) {
                  final isIncome = transaction.isIncome ?? false;
                  final icon = isIncome ? Icons.arrow_downward : Icons.arrow_upward;
                  final iconColor = isIncome ? Colors.green : Colors.red;
                  final amountColor = isIncome ? Colors.green : Colors.red;
                  final date = transaction.createdAt != null
                      ? DateFormat('MMM d').format(transaction.createdAt!)
                      : '';
                  
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.containerBG,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: iconColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(icon, color: iconColor),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                transaction.title ?? 'No Title',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: colors.primaryText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${transaction.category ?? 'No Category'} • $date',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: colors.disabledText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          "${isIncome ? '+' : '-'}\$${transaction.amount?.toStringAsFixed(2) ?? '0.00'}",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: amountColor,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyChart(Map<String, double> chartData, AppColors colors) {
    if (chartData.isEmpty) {
      return Center(
        child: Text(
          'No data for this month',
          style: TextStyle(color: colors.disabledText),
        ),
      );
    }

    final maxValue = chartData.values.isNotEmpty 
        ? chartData.values.reduce((a, b) => a > b ? a : b) 
        : 100;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Monthly Spending by Week",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 16),
        // Increased height from 150 to 180 to resolve the layout overflow
        SizedBox(
          height: 180, 
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: chartData.entries.map((entry) {
              // Normalized height based on max value
              final double barHeight = maxValue > 0 ? (entry.value / maxValue) * 120 : 0;
              
              return Column(
                mainAxisAlignment: MainAxisAlignment.end,
                mainAxisSize: MainAxisSize.min, // Prevents Column from taking infinite height
                children: [
                  Text(
                    "\$${entry.value.toStringAsFixed(0)}",
                    style: TextStyle(
                      fontSize: 10,
                      color: colors.disabledText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 30,
                    height: barHeight,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    entry.key,
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.disabledText,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}