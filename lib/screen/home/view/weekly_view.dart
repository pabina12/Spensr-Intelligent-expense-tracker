import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:spensr/common/ui/spending_bar_chart.dart';
import 'package:spensr/common/ui/spensr_card.dart';
import 'package:spensr/services/currency_service.dart';
import 'package:spensr/services/transaction_service.dart';
import 'package:spensr/theme/app_colors.dart';

class WeeklyView extends StatefulWidget {
  const WeeklyView({super.key});

  @override
  State<WeeklyView> createState() => _WeeklyViewState();
}

class _WeeklyViewState extends State<WeeklyView> {
  int? _selectedBarIndex;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final currency = context.watch<CurrencyProvider>().symbol;
    final transactionService = Provider.of<TransactionService>(context);

    final now = DateTime.now();
    final weekStart =
        DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final weekEnd = weekStart.add(const Duration(days: 6));

    final allWeekTransactions = transactionService.getTransactionsForDateRange(
      weekStart,
      DateTime(weekEnd.year, weekEnd.month, weekEnd.day, 23, 59, 59),
    );

    final chartEntries = _buildWeeklyChartEntries(transactionService, weekStart);

    final List<dynamic> displayTransactions;
    final String sectionLabel;
    if (_selectedBarIndex != null) {
      final selectedDay = weekStart.add(Duration(days: _selectedBarIndex!));
      displayTransactions = transactionService.getTransactionsForDay(
        DateTime(selectedDay.year, selectedDay.month, selectedDay.day),
      );
      sectionLabel = DateFormat('EEEE, MMM d').format(selectedDay);
    } else {
      displayTransactions = allWeekTransactions;
      sectionLabel = 'This Week';
    }

    final weeklyExpense = allWeekTransactions
        .where((tx) => !(tx.isIncome ?? false))
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));

    final weeklyIncome = allWeekTransactions
        .where((tx) => tx.isIncome ?? false)
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: SummaryTile(
                  label: 'Expense',
                  amount: '$currency${weeklyExpense.toStringAsFixed(2)}',
                  isIncome: false,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SummaryTile(
                  label: 'Income',
                  amount: '$currency${weeklyIncome.toStringAsFixed(2)}',
                  isIncome: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SpendingBarChart(
            title: 'Spending Trend',
            entries: chartEntries,
            currency: currency,
            emptyMessage: 'No transactions this week',
            selectedIndex: _selectedBarIndex,
            onBarTapped: (i) {
              setState(() {
                _selectedBarIndex = _selectedBarIndex == i ? null : i;
              });
            },
          ),
          const SizedBox(height: 24),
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
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
              else
                Text(
                  '${displayTransactions.length} items',
                  style: TextStyle(fontSize: 14, color: colors.disabledText),
                ),
            ],
          ),
          const SizedBox(height: 16),
          // ── Only show spinner if loading AND no data yet ────────────────
          if (transactionService.isLoading && transactionService.transactions.isEmpty)
            Center(child: CircularProgressIndicator(color: colors.primary))
          else if (displayTransactions.isEmpty)
            _buildEmptyState(colors, _selectedBarIndex != null)
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayTransactions.length > 10
                  ? 10
                  : displayTransactions.length,
              itemBuilder: (context, index) => _buildTransactionItem(
                  displayTransactions[index], colors, currency),
            ),
        ],
      ),
    );
  }

  List<BarChartEntry> _buildWeeklyChartEntries(
    TransactionService service,
    DateTime weekStart,
  ) {
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return List.generate(7, (i) {
      final day = weekStart.add(Duration(days: i));
      final txs = service
          .getTransactionsForDay(DateTime(day.year, day.month, day.day));
      return BarChartEntry(
        label: dayLabels[i],
        expense: txs
            .where((tx) => !(tx.isIncome ?? false))
            .fold(0.0, (s, tx) => s + (tx.amount ?? 0)),
        income: txs
            .where((tx) => tx.isIncome ?? false)
            .fold(0.0, (s, tx) => s + (tx.amount ?? 0)),
      );
    });
  }

  Widget _buildTransactionItem(dynamic tx, AppColors colors, String currency) {
    final isIncome = tx.isIncome ?? false;
    final color = isIncome ? colors.incomeColor : colors.expenseColor;
    final time = tx.createdAt != null
        ? DateFormat('h:mm a').format(tx.createdAt!)
        : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: colors.cardDecoration(radius: 12),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.12),
            child: Icon(
              isIncome ? Icons.south_west : Icons.north_east,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.title ?? 'Unknown',
                  style: TextStyle(
                      fontWeight: FontWeight.w500, color: colors.primaryText),
                ),
                Text(
                  '${tx.category ?? 'General'}${time.isNotEmpty ? ' • $time' : ''}',
                  style: TextStyle(fontSize: 12, color: colors.disabledText),
                ),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '-'}$currency${tx.amount?.toStringAsFixed(2)}',
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(AppColors colors, bool isDaySelected) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40),
      width: double.infinity,
      decoration: colors.cardDecoration(radius: 12),
      child: Column(
        children: [
          Icon(Icons.receipt_long, size: 48, color: colors.disabledText),
          const SizedBox(height: 12),
          Text(
            isDaySelected
                ? 'No transactions on this day.'
                : 'No transactions recorded this week.',
            style: TextStyle(color: colors.disabledText),
          ),
        ],
      ),
    );
  }
}