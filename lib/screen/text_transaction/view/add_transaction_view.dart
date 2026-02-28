import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/theme/app_theme_manager.dart';

@RoutePage()
class TransactionPage extends StatelessWidget {
  const TransactionPage({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅ Use the GLOBAL AppThemeManager from context, not a new instance
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => GetTransactionViewModel()..initialize()),
        ChangeNotifierProvider(create: (_) => AddTransactionViewModel()..fetchCategories()),
      ],
      child: Consumer2<GetTransactionViewModel, AddTransactionViewModel>(
        builder: (context, getViewModel, addViewModel, child) {
          // ✅ Read from the global theme manager
          final themeManager = context.watch<AppThemeManager>();
          final colors       = themeManager.colors;
          final isDark       = themeManager.isDark;

          return Scaffold(
            backgroundColor: colors.backgroundColor,
            appBar: AppBar(
              backgroundColor: colors.containerBG,
              elevation: 0,
              title: Text(
                'Transactions',
                style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.w600),
              ),
              centerTitle: true,
              iconTheme: IconThemeData(color: colors.primaryText),
              actions: [
                IconButton(
                  icon: Icon(Icons.add, color: colors.primaryText),
                  onPressed: () => _showAddTransactionModal(context, addViewModel, getViewModel),
                ),
              ],
            ),
            body: getViewModel.isBusy
                ? Center(child: CircularProgressIndicator(color: colors.primary))
                : _buildContent(getViewModel, colors, isDark),
            floatingActionButton: FloatingActionButton(
              backgroundColor: colors.primary,
              onPressed: () => _showAddTransactionModal(context, addViewModel, getViewModel),
              child: const Icon(Icons.add, color: Colors.white),
            ),
          );
        },
      ),
    );
  }

  void _showAddTransactionModal(
    BuildContext context,
    AddTransactionViewModel addViewModel,
    GetTransactionViewModel getViewModel,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddTransactionSheet(
        addViewModel: addViewModel,
        getViewModel: getViewModel,
      ),
    );
  }

  Widget _buildContent(
    GetTransactionViewModel viewModel,
    AppColors colors,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildWeekNavigation(viewModel, colors),
          const SizedBox(height: 16),
          _buildSummaryCards(viewModel, colors),
          const SizedBox(height: 20),
          _buildWeeklyChart(viewModel, colors),
          const SizedBox(height: 20),
          _buildDayLabel(viewModel, colors),
          const SizedBox(height: 16),
          Expanded(child: _buildTransactionList(viewModel, colors)),
        ],
      ),
    );
  }

  Widget _buildWeekNavigation(GetTransactionViewModel viewModel, AppColors colors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.containerBG,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: colors.solidBlack.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back_ios_rounded, size: 20, color: colors.primaryText),
            onPressed: viewModel.goToPreviousWeek,
          ),
          Text(
            viewModel.formattedWeekRange,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: colors.primaryText,
            ),
          ),
          IconButton(
            icon: Icon(Icons.arrow_forward_ios_rounded, size: 20, color: colors.primaryText),
            onPressed: viewModel.goToNextWeek,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(GetTransactionViewModel viewModel, AppColors colors) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            label:  'Expense',
            amount: '-\$${viewModel.totalExpense.toStringAsFixed(2)}',
            color:  Colors.red,
            colors: colors,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            label:  'Income',
            amount: '+\$${viewModel.totalIncome.toStringAsFixed(2)}',
            color:  Colors.green,
            colors: colors,
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyChart(GetTransactionViewModel viewModel, AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.containerBG,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.solidBlack.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Day labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: viewModel.days.map((day) {
              final index      = viewModel.days.indexOf(day);
              final isSelected = viewModel.selectedDayIndex == index;
              return GestureDetector(
                onTap: () => viewModel.setSelectedDay(isSelected ? null : index),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colors.primary.withOpacity(0.15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    day,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? colors.primary : colors.primaryText,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          // Bars
          SizedBox(
            height: 120,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) {
                final isSelected    = viewModel.selectedDayIndex == index;
                final expenseHeight = viewModel.expenseHeights[index];
                final incomeHeight  = viewModel.incomeHeights[index];
                return GestureDetector(
                  onTap: () => viewModel.setSelectedDay(isSelected ? null : index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (incomeHeight > 0)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: incomeHeight,
                          width: 20,
                          margin: const EdgeInsets.only(bottom: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(isSelected ? 0.9 : 0.6),
                            borderRadius: const BorderRadius.only(
                              topLeft:  Radius.circular(4),
                              topRight: Radius.circular(4),
                            ),
                          ),
                        ),
                      if (expenseHeight > 0)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: expenseHeight,
                          width: 20,
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(isSelected ? 0.9 : 0.6),
                            borderRadius: const BorderRadius.only(
                              bottomLeft:  Radius.circular(4),
                              bottomRight: Radius.circular(4),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayLabel(GetTransactionViewModel viewModel, AppColors colors) {
    final dayLabel = viewModel.selectedDayIndex != null
        ? viewModel.fullDayNames[viewModel.selectedDayIndex!]
        : "All Days";
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        dayLabel,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: colors.primaryText,
        ),
      ),
    );
  }

  Widget _buildTransactionList(GetTransactionViewModel viewModel, AppColors colors) {
    final transactions = viewModel.selectedDayIndex != null
        ? viewModel.filteredTransactionsForSelectedDay
        : viewModel.transactions;

    if (transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long, size: 60, color: colors.disabledText),
            const SizedBox(height: 16),
            Text(
              "No transactions found",
              style: TextStyle(fontSize: 16, color: colors.disabledText),
            ),
            const SizedBox(height: 8),
            Text(
              "Tap the + button to add your first transaction",
              style: TextStyle(
                fontSize: 14,
                color: colors.disabledText.withOpacity(0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: transactions.length,
      itemBuilder: (context, index) {
        final transaction = transactions[index];
        final isIncome    = transaction.isIncome == true;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.containerBG,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: colors.solidBlack.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isIncome
                      ? Colors.green.withOpacity(0.15)
                      : Colors.red.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                  color: isIncome ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.title ?? "Untitled",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      transaction.category ?? "Uncategorized",
                      style: TextStyle(fontSize: 14, color: colors.disabledText),
                    ),
                  ],
                ),
              ),
              Text(
                "${isIncome ? '+' : '-'}\$${transaction.amount?.toStringAsFixed(2) ?? '0.00'}",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isIncome ? Colors.green : Colors.red,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Summary Card ──────────────────────────────────────────────────────────────
class _SummaryCard extends StatelessWidget {
  final String    label;
  final String    amount;
  final Color     color;
  final AppColors colors;

  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.containerBG,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.solidBlack.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: colors.disabledText)),
          const SizedBox(height: 8),
          Text(
            amount,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

// ── Add Transaction Sheet ─────────────────────────────────────────────────────
class _AddTransactionSheet extends StatelessWidget {
  final AddTransactionViewModel addViewModel;
  final GetTransactionViewModel getViewModel;

  const _AddTransactionSheet({
    required this.addViewModel,
    required this.getViewModel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<AppThemeManager>().colors;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Container(
        decoration: BoxDecoration(
          color: colors.backgroundColor,
          borderRadius: const BorderRadius.only(
            topLeft:  Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ──────────────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Add Transaction',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: colors.primaryText,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: colors.primaryText),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ── Title Input ──────────────────────────────────────────────
                _InputCard(
                  colors: colors,
                  label: 'Title',
                  child: TextField(
                    controller: addViewModel.transactionTitle,
                    focusNode:  addViewModel.titleFocusNode,
                    style: TextStyle(color: colors.primaryText, fontSize: 16),
                    decoration: InputDecoration(
                      hintText:        'Enter transaction title',
                      hintStyle:       TextStyle(color: colors.disabledText),
                      border:          InputBorder.none,
                      contentPadding:  EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Amount Input ─────────────────────────────────────────────
                _InputCard(
                  colors: colors,
                  label: 'Amount',
                  child: Row(
                    children: [
                      // Income/Expense toggle
                      Container(
                        decoration: BoxDecoration(
                          color: colors.containerBG2,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            _ToggleButton(
                              label:      'Expense',
                              isSelected: !addViewModel.isIncome,
                              colors:     colors,
                              onTap:      () => addViewModel.onSignChange(false),
                            ),
                            _ToggleButton(
                              label:      'Income',
                              isSelected: addViewModel.isIncome,
                              colors:     colors,
                              onTap:      () => addViewModel.onSignChange(true),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller:   addViewModel.transactionAmount,
                          focusNode:    addViewModel.amountFocusNode,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: TextStyle(
                            color:      addViewModel.isIncome ? Colors.green : Colors.red,
                            fontSize:   18,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            hintText:    '0.00',
                            hintStyle:   TextStyle(color: colors.disabledText),
                            border:      InputBorder.none,
                            prefixText:  '\$ ',
                            prefixStyle: TextStyle(
                              color:      addViewModel.isIncome ? Colors.green : Colors.red,
                              fontSize:   18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ── Categories ───────────────────────────────────────────────
                Text(
                  'Category',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
                const SizedBox(height: 16),
                addViewModel.isBusy
                    ? Center(child: CircularProgressIndicator(color: colors.primary))
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: addViewModel.categories.map((category) {
                            final isSelected = addViewModel.selectedCategory == category.title;
                            return GestureDetector(
                              onTap: () => addViewModel.selectCategory(category.title ?? ''),
                              child: Container(
                                margin: const EdgeInsets.only(right: 12),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: isSelected ? colors.primary : colors.containerBG,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected ? colors.primary : colors.containerBG2,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(category.emoji ?? '📁',
                                        style: const TextStyle(fontSize: 16)),
                                    const SizedBox(width: 8),
                                    Text(
                                      category.title ?? 'Unnamed',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: isSelected ? Colors.white : colors.primaryText,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                const SizedBox(height: 32),

                // ── Save Button ──────────────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: addViewModel.canAddTransaction
                        ? () async {
                            await addViewModel.onSaveTransactionPressed();
                            Navigator.pop(context);
                            await getViewModel.getSyncedTransactions();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:         Text('Transaction added successfully!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:         colors.primary,
                      disabledBackgroundColor: colors.disabled,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: addViewModel.isBusy
                        ? const SizedBox(
                            height: 20,
                            width:  20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save Transaction',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Input Card ────────────────────────────────────────────────────────────────
class _InputCard extends StatelessWidget {
  final AppColors colors;
  final String    label;
  final Widget    child;

  const _InputCard({
    required this.colors,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.containerBG,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.solidBlack.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: colors.disabledText,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

// ── Toggle Button ─────────────────────────────────────────────────────────────
class _ToggleButton extends StatelessWidget {
  final String    label;
  final bool      isSelected;
  final AppColors colors;
  final VoidCallback onTap;

  const _ToggleButton({
    required this.label,
    required this.isSelected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : colors.disabledText,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}