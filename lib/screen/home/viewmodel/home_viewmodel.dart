import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/services/transaction_service.dart';

class HomeViewModel extends ChangeNotifier {
  DateTime _selectedDate = DateTime.now();
  DateTime get selectedDate => _selectedDate;

  DateTime get today => DateTime.now();

  DateTime get weekStart {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - (now.weekday - 1));
  }

  DateTime get weekEnd => weekStart.add(const Duration(days: 6));

  DateTime get monthStart => DateTime(_selectedDate.year, _selectedDate.month, 1);
  DateTime get monthEnd => DateTime(_selectedDate.year, _selectedDate.month + 1, 0);

  void changeMonth(int delta) {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + delta, 1);
    notifyListeners();
  }

  double getDailyExpense(BuildContext context) {
    final service = Provider.of<TransactionService>(context, listen: false);
    return service.getTotalExpenseForDateRange(today, today);
  }

  double getDailyIncome(BuildContext context) {
    final service = Provider.of<TransactionService>(context, listen: false);
    return service.getTotalIncomeForDateRange(today, today);
  }

  List<TransactionModel> getDailyTransactions(BuildContext context) {
    final service = Provider.of<TransactionService>(context, listen: false);
    return service.getTransactionsForDay(today);
  }

  double getWeeklyExpense(BuildContext context) {
    final service = Provider.of<TransactionService>(context, listen: false);
    return service.getTotalExpenseForDateRange(weekStart, weekEnd);
  }

  double getWeeklyIncome(BuildContext context) {
    final service = Provider.of<TransactionService>(context, listen: false);
    return service.getTotalIncomeForDateRange(weekStart, weekEnd);
  }

  List<TransactionModel> getWeeklyTransactions(BuildContext context) {
    final service = Provider.of<TransactionService>(context, listen: false);
    return service.getTransactionsForDateRange(weekStart, weekEnd);
  }

  Map<String, double> getWeeklyChartData(BuildContext context) {
    final service = Provider.of<TransactionService>(context, listen: false);
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final data = <String, double>{};

    for (int i = 0; i < 7; i++) {
      final day = weekStart.add(Duration(days: i));
      double dayExpense = service.getTransactionsForDay(day)
          .where((tx) => tx.isIncome == false)
          .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
      data[days[i]] = dayExpense;
    }

    return data;
  }

  double getMonthlyExpense(BuildContext context) {
    final service = Provider.of<TransactionService>(context, listen: false);
    return service.getTotalExpenseForDateRange(monthStart, monthEnd);
  }

  double getMonthlyIncome(BuildContext context) {
    final service = Provider.of<TransactionService>(context, listen: false);
    return service.getTotalIncomeForDateRange(monthStart, monthEnd);
  }

  List<TransactionModel> getMonthlyTransactions(BuildContext context) {
    final service = Provider.of<TransactionService>(context, listen: false);
    return service.getTransactionsForDateRange(monthStart, monthEnd);
  }

  Map<String, Map<String, double>> getMonthlyChartData(BuildContext context) {
    final service = Provider.of<TransactionService>(context, listen: false);

    final expenseByWeek = <String, double>{};
    final incomeByWeek = <String, double>{};

    for (final w in ['W1', 'W2', 'W3', 'W4']) {
      expenseByWeek[w] = 0;
      incomeByWeek[w] = 0;
    }

    final transactions = service.getTransactionsForDateRange(monthStart, monthEnd);

    for (final tx in transactions) {
      if (tx.createdAt == null) continue;
      final day = tx.createdAt!.day;
      final String week;
      if (day <= 7) {
        week = 'W1';
      } else if (day <= 14) {
        week = 'W2';
      } else if (day <= 21) {
        week = 'W3';
      } else {
        week = 'W4';
      }

      if (tx.isIncome == true) {
        incomeByWeek[week] = (incomeByWeek[week] ?? 0) + (tx.amount ?? 0);
      } else {
        expenseByWeek[week] = (expenseByWeek[week] ?? 0) + (tx.amount ?? 0);
      }
    }

    return {
      'expense': expenseByWeek,
      'income': incomeByWeek,
    };
  }

  String getMonthName() {
    return ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
            'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][_selectedDate.month - 1];
  }

  String getFormattedWeekRange() {
    final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${weekStart.day} ${monthNames[weekStart.month - 1]} - ${weekEnd.day} ${monthNames[weekEnd.month - 1]}, ${weekStart.year}';
  }
}