import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/screen/category/view/add_new_categories.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/theme/app_theme_manager.dart';

@RoutePage()
class TransactionPage extends StatelessWidget {
  const TransactionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => GetTransactionViewModel()..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => AddTransactionViewModel()..fetchCategories(),
        ),
      ],
      child:
          Consumer3<
            GetTransactionViewModel,
            AddTransactionViewModel,
            AppThemeManager
          >(
            builder:
                (context, getViewModel, addViewModel, themeManager, child) {
                  final colors = themeManager.colors;
                  final isDark = themeManager.isDark;

                  return Scaffold(
                    backgroundColor: colors.backgroundColor,
                    appBar: AppBar(
                      backgroundColor: colors.containerBG,
                      elevation: 0,
                      title: Text(
                        'Transactions',
                        style: TextStyle(
                          color: colors.primaryText,
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                        ),
                      ),
                      centerTitle: false,
                      iconTheme: IconThemeData(color: colors.primaryText),
                    ),
                    body: getViewModel.isBusy
                        ? Center(
                            child: CircularProgressIndicator(
                              color: colors.primary,
                            ),
                          )
                        : _buildContent(context, getViewModel, colors, isDark),
                    floatingActionButton: FloatingActionButton.extended(
                      elevation: 4,
                      backgroundColor: colors.primary,
                      onPressed: () => showAddTransactionModal(
                        context,
                        addViewModel,
                        getViewModel,
                      ),
                      label: const Text(
                        "Add",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      icon: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  );
                },
          ),
    );
  }

static void showAddTransactionModal(
  BuildContext context,
  AddTransactionViewModel addViewModel,
  GetTransactionViewModel getViewModel,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: getViewModel),  // ← .value
        ChangeNotifierProvider.value(value: addViewModel),  // ← .value
      ],
      child: Consumer2<GetTransactionViewModel, AddTransactionViewModel>(
        builder: (context, getViewModel, addViewModel, child) {
          return _AddTransactionSheet(
            addViewModel: addViewModel,
            getViewModel: getViewModel,
          );
        },
      ),
    ),
  );
}

  Widget _buildContent(
    BuildContext context,
    GetTransactionViewModel viewModel,
    AppColors colors,
    bool isDark,
  ) {
    return RefreshIndicator(
      onRefresh: () => viewModel.getSyncedTransactions(),
      color: colors.primary,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // _buildWeekNavigation(viewModel, colors),
                  // const SizedBox(height: 16),
                  _buildSummaryCards(viewModel, colors),
                  const SizedBox(height: 20),
                  _buildWeeklyChart(viewModel, colors),
                  const SizedBox(height: 24),
                  _buildDayLabel(viewModel, colors),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          _buildTransactionList(context, viewModel, colors),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildWeekNavigation(
    GetTransactionViewModel viewModel,
    AppColors colors,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: colors.containerBG,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.containerBG2.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(
              Icons.chevron_left_rounded,
              size: 28,
              color: colors.primaryText,
            ),
            onPressed: viewModel.goToPreviousWeek,
          ),
          Text(
            viewModel.formattedWeekRange,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: colors.primaryText,
              letterSpacing: -0.2,
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.chevron_right_rounded,
              size: 28,
              color: colors.primaryText,
            ),
            onPressed: viewModel.goToNextWeek,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(
    GetTransactionViewModel viewModel,
    AppColors colors,
  ) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            label: 'Expense',
            amount: '-\$${viewModel.totalExpense.toStringAsFixed(2)}',
            color: Colors.redAccent,
            icon: Icons.arrow_downward_rounded,
            colors: colors,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            label: 'Income',
            amount: '+\$${viewModel.totalIncome.toStringAsFixed(2)}',
            color: Colors.greenAccent.shade700,
            icon: Icons.arrow_upward_rounded,
            colors: colors,
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyChart(
    GetTransactionViewModel viewModel,
    AppColors colors,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.containerBG,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: viewModel.days.map((day) {
              final index = viewModel.days.indexOf(day);
              final isSelected = viewModel.selectedDayIndex == index;
              return GestureDetector(
                onTap: () =>
                    viewModel.setSelectedDay(isSelected ? null : index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? colors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    day,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? Colors.white : colors.disabledText,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 120,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) {
                final isSelected = viewModel.selectedDayIndex == index;
                final expenseHeight = viewModel.expenseHeights[index];
                final incomeHeight = viewModel.incomeHeights[index];
                return GestureDetector(
                  onTap: () =>
                      viewModel.setSelectedDay(isSelected ? null : index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (incomeHeight > 0)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.elasticOut,
                          height: incomeHeight,
                          width: 12,
                          margin: const EdgeInsets.only(bottom: 2),
                          decoration: BoxDecoration(
                            color: Colors.greenAccent.shade700.withOpacity(
                              isSelected ? 1.0 : 0.4,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      if (expenseHeight > 0)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.elasticOut,
                          height: expenseHeight,
                          width: 12,
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(
                              isSelected ? 1.0 : 0.4,
                            ),
                            borderRadius: BorderRadius.circular(4),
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
        : "Recent Activity";
    return Text(
      dayLabel,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: colors.primaryText,
      ),
    );
  }

  Widget _buildTransactionList(
    BuildContext context,
    GetTransactionViewModel viewModel,
    AppColors colors,
  ) {
    final transactions = viewModel.selectedDayIndex != null
        ? viewModel.filteredTransactionsForSelectedDay
        : viewModel.transactions;

    if (transactions.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_rounded,
              size: 80,
              color: colors.disabledText.withOpacity(0.2),
            ),
            const SizedBox(height: 16),
            Text(
              "No transactions found",
              style: TextStyle(
                fontSize: 16,
                color: colors.disabledText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final transaction = transactions[index];
          final isIncome = transaction.isIncome == true;

          return Dismissible(
            key: Key(transaction.id?.toString() ?? index.toString()),
            direction: DismissDirection.horizontal,
            confirmDismiss: (direction) async {
              if (direction == DismissDirection.endToStart) {
                return await _showDeleteConfirmation(context, colors);
              } else {
                _handleEditTransaction(context, transaction);
                return false;
              }
            },
            onDismissed: (direction) async {
    if (direction == DismissDirection.endToStart) {
      final result = await viewModel.deleteTransaction(transaction.id!);
      if (result.success) {
        await viewModel.getSyncedTransactions(); // ✅ refresh list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Delete failed: ${result.message}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  },
            background: _buildSwipeBackground(
              alignment: Alignment.centerLeft,
              color: Colors.blueAccent,
              icon: Icons.edit_rounded,
              label: "Edit",
            ),
            secondaryBackground: _buildSwipeBackground(
              alignment: Alignment.centerRight,
              color: Colors.redAccent,
              icon: Icons.delete_outline_rounded,
              label: "Delete",
            ),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.containerBG,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: (isIncome ? Colors.green : Colors.red).withOpacity(
                        0.1,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      transaction.emoji ?? (isIncome ? "💰" : "💸"),
                      style: const TextStyle(fontSize: 26),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.title ?? "Untitled",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: colors.primaryText,
                          ),
                        ),
                        Text(
                          transaction.category ?? "Uncategorized",
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.disabledText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "${isIncome ? '+' : '-'}\$${transaction.amount?.toStringAsFixed(2) ?? '0.00'}",
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: isIncome
                          ? Colors.greenAccent.shade700
                          : Colors.redAccent,
                    ),
                  ),
                ],
              ),
            ),
          );
        }, childCount: transactions.length),
      ),
    );
  }

  Widget _buildSwipeBackground({
    required Alignment alignment,
    required Color color,
    required IconData icon,
    required String label,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: alignment,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (alignment == Alignment.centerLeft)
            Icon(icon, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          if (alignment == Alignment.centerRight)
            Icon(icon, color: Colors.white),
        ],
      ),
    );
  }

  Future<bool?> _showDeleteConfirmation(
    BuildContext context,
    AppColors colors,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colors.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          "Delete Transaction?",
          style: TextStyle(
            color: colors.primaryText,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          "This action cannot be undone.",
          style: TextStyle(color: colors.disabledText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("Cancel", style: TextStyle(color: colors.disabledText)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _handleEditTransaction(BuildContext context, dynamic transaction) {
    final addViewModel = Provider.of<AddTransactionViewModel>(
      context,
      listen: false,
    );
    final getViewModel = Provider.of<GetTransactionViewModel>(
      context,
      listen: false,
    );

    // 1. Populate the view model with existing data
    addViewModel.isEditing = true;
    addViewModel.editingId =
        transaction.id; // Ensure your model has an 'id' field
    addViewModel.transactionTitle.text = transaction.title ?? "";
    addViewModel.transactionAmount.text = transaction.amount?.toString() ?? "";
    addViewModel.onSignChange(transaction.isIncome ?? false);
    addViewModel.selectCategory(transaction.category ?? "");

showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (ctx) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: getViewModel),  // ← .value
      ChangeNotifierProvider.value(value: addViewModel),  // ← .value
    ],
    child: _AddTransactionSheet(
      addViewModel: addViewModel,
      getViewModel: getViewModel,
    ),
  ),
).then((_) {
  addViewModel.isEditing = false;
  addViewModel.editingId = null;
  addViewModel.transactionTitle.clear();
  addViewModel.transactionAmount.clear();
});
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;
  final IconData icon;
  final AppColors colors;

  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.containerBG,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: colors.disabledText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            child: Text(
              amount,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: color,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 48,
                      height: 5,
                      decoration: BoxDecoration(
                        color: colors.disabledText.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Change 'New Transaction' to:
                      Text(
                        addViewModel.isEditing
                            ? 'Edit Transaction'
                            : 'New Transaction',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: colors.primaryText,
                        ),
                      ),
                      CircleAvatar(
                        backgroundColor: colors.containerBG,
                        child: IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: colors.primaryText,
                            size: 20,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _InputCard(
                    colors: colors,
                    label: 'DESCRIPTION',
                    child: TextField(
                      controller: addViewModel.transactionTitle,
                      focusNode: addViewModel.titleFocusNode,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(
                        color: colors.primaryText,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Dinner, Rent...',
                        hintStyle: TextStyle(
                          color: colors.disabledText.withOpacity(0.4),
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _InputCard(
                    colors: colors,
                    label: 'AMOUNT',
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: colors.backgroundColor,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              _ToggleButton(
                                label: 'Exp',
                                isSelected: !addViewModel.isIncome,
                                colors: colors,
                                onTap: () => addViewModel.onSignChange(false),
                              ),
                              _ToggleButton(
                                label: 'Inc',
                                isSelected: addViewModel.isIncome,
                                colors: colors,
                                onTap: () => addViewModel.onSignChange(true),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: addViewModel.transactionAmount,
                            focusNode: addViewModel.amountFocusNode,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              color: addViewModel.isIncome
                                  ? Colors.greenAccent.shade700
                                  : Colors.redAccent,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                            ),
                            decoration: InputDecoration(
                              hintText: '0.00',
                              hintStyle: TextStyle(
                                color: colors.disabledText.withOpacity(0.2),
                              ),
                              border: InputBorder.none,
                              prefixText: '\$ ',
                              prefixStyle: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'CATEGORY',
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.disabledText,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  addViewModel.isBusy
                      ? Center(
                          child: CircularProgressIndicator(
                            color: colors.primary,
                          ),
                        )
                      : SizedBox(
                          height: 50,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: addViewModel.categories.length + 1,
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return _buildAddButton(context, colors);
                              }

                              final category =
                                  addViewModel.categories[index - 1];
                              final isSelected =
                                  addViewModel.selectedCategory ==
                                  category.title;

                              return _buildCategoryChip(
                                context,
                                category,
                                isSelected,
                                colors,
                              );
                            },
                          ),
                        ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      onPressed:
                          addViewModel.canAddTransaction && !addViewModel.isBusy
                          ? () async {
                              if (addViewModel.isEditing) {
                                await addViewModel
                                    .updateTransaction(); // You'll implement this in ViewModel
                              } else {
                                await addViewModel.onSaveTransactionPressed();
                              }
                              Navigator.pop(context);
                              await getViewModel.getSyncedTransactions();
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: addViewModel.isEditing
                            ? Colors.blueAccent
                            : colors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: Text(
                        addViewModel.isEditing
                            ? 'Update Changes'
                            : 'Confirm Transaction',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- Missing Helper Methods Added Below ---

  Widget _buildAddButton(BuildContext context, AppColors colors) {
    return GestureDetector(
      onTap: () async {
        final result = await showModalBottomSheet<bool>(
          context: context,
          builder: (context) => const AddNewCategories(),
        );
        if (result == true) {
          await addViewModel.fetchCategories();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: colors.containerBG,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.primary.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Icon(Icons.add_rounded, color: colors.primary, size: 20),
            const SizedBox(width: 4),
            Text(
              "Add",
              style: TextStyle(
                color: colors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(
    BuildContext context,
    dynamic category,
    bool isSelected,
    AppColors colors,
  ) {
    return GestureDetector(
      onTap: () => addViewModel.selectCategory(category.title ?? ''),
      onLongPress: () async {
        bool? confirm = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: colors.backgroundColor,
            title: Text(
              "Delete ${category.title}?",
              style: TextStyle(color: colors.primaryText),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("No"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Yes", style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        );

        if (confirm == true) {
          await addViewModel.deleteCategory(category.id.toString());
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : colors.containerBG,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Text(category.emoji ?? '📁', style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text(
              category.title ?? '',
              style: TextStyle(
                fontSize: 14,
                color: isSelected ? Colors.white : colors.primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InputCard extends StatelessWidget {
  final AppColors colors;
  final String label;
  final Widget child;

  const _InputCard({
    required this.colors,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: colors.containerBG,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: colors.disabledText,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  final String label;
  final bool isSelected;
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : colors.disabledText,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
