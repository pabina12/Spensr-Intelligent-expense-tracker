import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:spensr/common/ui/spending_bar_chart.dart';
import 'package:spensr/common/ui/spensr_card.dart';
import 'package:spensr/screen/home/viewmodel/home_viewmodel.dart';
import 'package:spensr/services/currency_service.dart';
import 'package:spensr/services/transaction_service.dart';
import 'package:spensr/theme/app_colors.dart';

class MonthlyView extends StatefulWidget {
  const MonthlyView({super.key});

  @override
  State<MonthlyView> createState() => _MonthlyViewState();
}

class _MonthlyViewState extends State<MonthlyView> {
  int? _selectedBarIndex;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final currency = context.watch<CurrencyProvider>().symbol;
    final homeViewModel = Provider.of<HomeViewModel>(context);

    final monthlyExpense = homeViewModel.getMonthlyExpense(context);
    final monthlyIncome = homeViewModel.getMonthlyIncome(context);
    final monthlyTransactions = homeViewModel.getMonthlyTransactions(context);
    final monthlyChartData = homeViewModel.getMonthlyChartData(context);
    final chartEntries = _buildMonthlyChartEntries(monthlyChartData);
    final balance = monthlyIncome - monthlyExpense;
    final isPositive = balance >= 0;

    // Filter transactions by selected week
    const weekLabels = ['W1', 'W2', 'W3', 'W4'];
    final List<dynamic> displayTransactions;
    final String sectionLabel;

    if (_selectedBarIndex != null) {
      final weekKey = weekLabels[_selectedBarIndex!];
      displayTransactions = monthlyTransactions.where((tx) {
        if (tx.createdAt == null) return false;
        final day = tx.createdAt!.day;
        switch (weekKey) {
          case 'W1': return day <= 7;
          case 'W2': return day > 7 && day <= 14;
          case 'W3': return day > 14 && day <= 21;
          case 'W4': return day > 21;
          default:   return false;
        }
      }).toList();
      final month = homeViewModel.getMonthName();
      final weekNum = _selectedBarIndex! + 1;
      sectionLabel = '$month – Week $weekNum';
    } else {
      displayTransactions = monthlyTransactions;
      sectionLabel = 'This Month';
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Month navigator ──────────────────────────────────────────────
          SpensrCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back_ios,
                      color: colors.primaryText, size: 20),
                  onPressed: () {
                    setState(() => _selectedBarIndex = null);
                    homeViewModel.changeMonth(-1);
                  },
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
                      'Total: $currency${balance.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: isPositive
                            ? colors.incomeColor
                            : colors.expenseColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(Icons.arrow_forward_ios,
                      color: colors.primaryText, size: 20),
                  onPressed: _canGoForward(homeViewModel.selectedDate)
                      ? () {
                          setState(() => _selectedBarIndex = null);
                          homeViewModel.changeMonth(1);
                        }
                      : null,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Summary tiles ────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: SummaryTile(
                  label: 'Expense',
                  amount: '$currency${monthlyExpense.toStringAsFixed(2)}',
                  isIncome: false,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SummaryTile(
                  label: 'Income',
                  amount: '$currency${monthlyIncome.toStringAsFixed(2)}',
                  isIncome: true,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── Bar chart (tappable) ─────────────────────────────────────────
          SpendingBarChart(
            title: 'Monthly Spending by Week',
            entries: chartEntries,
            currency: currency,
            emptyMessage: 'No transactions this month',
            selectedIndex: _selectedBarIndex,
            onBarTapped: (i) {
              setState(() {
                _selectedBarIndex = _selectedBarIndex == i ? null : i;
              });
            },
          ),

          const SizedBox(height: 24),

          // ── Transaction list header ──────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  sectionLabel,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
              ),
              if (_selectedBarIndex != null)
                GestureDetector(
                  onTap: () => setState(() => _selectedBarIndex = null),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.close, size: 14, color: colors.primary),
                        const SizedBox(width: 4),
                        Text(
                          'Clear',
                          style: TextStyle(
                              fontSize: 12,
                              color: colors.primary,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                )
              else if (monthlyTransactions.isNotEmpty)
                Text(
                  '${monthlyTransactions.length} transactions',
                  style: TextStyle(fontSize: 14, color: colors.disabledText),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // ── Transaction list ─────────────────────────────────────────────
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
              if (displayTransactions.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(32),
                  width: double.infinity,
                  decoration: colors.cardDecoration(radius: 12),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long,
                          size: 60, color: colors.disabledText),
                      const SizedBox(height: 16),
                      Text(
                        _selectedBarIndex != null
                            ? 'No transactions in this week.'
                            : 'No transactions this month',
                        style: TextStyle(
                            fontSize: 16, color: colors.disabledText),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: displayTransactions.take(10).map((tx) {
                  final isIncome = tx.isIncome ?? false;
                  final iconColor =
                      isIncome ? colors.incomeColor : colors.expenseColor;
                  final date = tx.createdAt != null
                      ? DateFormat('MMM d').format(tx.createdAt!)
                      : '';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: colors.cardDecoration(radius: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: iconColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            isIncome
                                ? Icons.arrow_downward
                                : Icons.arrow_upward,
                            color: iconColor,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tx.title ?? 'No Title',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: colors.primaryText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${tx.category ?? 'No Category'} • $date',
                                style: TextStyle(
                                    fontSize: 14, color: colors.disabledText),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${isIncome ? '+' : '-'}$currency${tx.amount?.toStringAsFixed(2) ?? '0.00'}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: iconColor,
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

  List<BarChartEntry> _buildMonthlyChartEntries(
    Map<String, Map<String, double>> monthlyChartData,
  ) {
    const weeks = ['W1', 'W2', 'W3', 'W4'];
    final expenseData = monthlyChartData['expense'] ?? {};
    final incomeData = monthlyChartData['income'] ?? {};
    return weeks
        .map((w) => BarChartEntry(
              label: w,
              expense: expenseData[w] ?? 0,
              income: incomeData[w] ?? 0,
            ))
        .toList();
  }

  bool _canGoForward(DateTime selectedDate) {
    final now = DateTime.now();
    return DateTime(selectedDate.year, selectedDate.month)
        .isBefore(DateTime(now.year, now.month));
  }
}
