import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/screen/home/viewmodel/home_viewmodel.dart';
import 'package:spensr/services/transaction_service.dart';
import 'package:intl/intl.dart'; // Add this import for DateFormat

class DailyView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final homeViewModel = Provider.of<HomeViewModel>(context);
    final transactionService = Provider.of<TransactionService>(context);
    
    // Get today's date for filtering
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final todayEnd = todayStart.add(const Duration(days: 1));
    
    // Filter transactions for today
    final dailyTransactions = transactionService.transactions.where((transaction) {
      if (transaction.createdAt == null) return false;
      final createdAt = transaction.createdAt!;
      return createdAt.isAfter(todayStart) && createdAt.isBefore(todayEnd);
    }).toList();
    
    // Calculate daily totals
    final dailyExpense = dailyTransactions
        .where((tx) => tx.isIncome == false || tx.isIncome == null)
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
    
    final dailyIncome = dailyTransactions
        .where((tx) => tx.isIncome == true)
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
    
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Expense and Income Cards
            Row(
              children: [
                // Expense Card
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
                          "-\$${dailyExpense.toStringAsFixed(2)}",
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Income Card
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
                          "+\$${dailyIncome.toStringAsFixed(2)}",
                          style: TextStyle(
                            fontSize: 28,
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

            const SizedBox(height: 24),

            // Today Header
            Text(
              DateFormat('EEEE, MMMM d').format(DateTime.now()),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: colors.primaryText,
              ),
            ),

            const SizedBox(height: 16),

            // Transactions List
            if (transactionService.isLoading) 
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: CircularProgressIndicator(color: colors.primary),
                ),
              )
            else if (dailyTransactions.isEmpty)
              Container(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.receipt_long, size: 60, color: colors.disabledText),
                    const SizedBox(height: 16),
                    Text(
                      "No transactions today",
                      style: TextStyle(
                        fontSize: 16,
                        color: colors.disabledText,
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: dailyTransactions.map((transaction) {
                  final isIncome = transaction.isIncome ?? false;
                  final icon = isIncome ? Icons.arrow_downward : Icons.arrow_upward;
                  final iconColor = isIncome ? Colors.green : Colors.red;
                  final amountColor = isIncome ? Colors.green : Colors.red;
                  final time = transaction.createdAt != null
                      ? DateFormat('h:mm a').format(transaction.createdAt!)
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
                                '${transaction.category ?? 'No Category'} • $time',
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
              ),
            
            // Refresh button
            if (!transactionService.isLoading)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Center(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      transactionService.fetchTransactions();
                      // Also notify HomeViewModel if it has its own refresh method
                      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
                      homeViewModel.notifyListeners();
                                        },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh'),
                  ),
                ),
              ),
            
            // Balance card (optional - you can add this)
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.containerBG,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: dailyIncome - dailyExpense >= 0 ? Colors.green : Colors.red,
                  width: 2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Today's Balance",
                    style: TextStyle(
                      fontSize: 16,
                      color: colors.primaryText,
                    ),
                  ),
                  Text(
                    "${dailyIncome - dailyExpense >= 0 ? '+' : ''}\$${(dailyIncome - dailyExpense).toStringAsFixed(2)}",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: dailyIncome - dailyExpense >= 0 ? Colors.green : Colors.red,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}