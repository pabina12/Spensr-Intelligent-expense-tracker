import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/services/budget_service.dart';
import 'package:spensr/screen/home/budget/viewmodel/budget_model.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';
import 'package:spensr/screen/category/view/add_new_categories.dart';
import 'package:spensr/services/currency_service.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/screen/subscription/view/premium_page.dart';

class BudgetManagementScreen extends StatefulWidget {
  final String email;
  const BudgetManagementScreen({Key? key, required this.email}) : super(key: key);

  @override
  State<BudgetManagementScreen> createState() => _BudgetManagementScreenState();
}

class _BudgetManagementScreenState extends State<BudgetManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BudgetService>().fetchBudgets(widget.email);
    });
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        padding: EdgeInsets.zero,
        backgroundColor: Colors.transparent,
        elevation: 0,
        duration: const Duration(seconds: 3),
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF1A2E1A),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.green.shade700, width: 1),
            boxShadow: [
              BoxShadow(color: Colors.green.withOpacity(0.2), blurRadius: 12, offset: const Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: Colors.green.shade700, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14))),
            ],
          ),
        ),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        padding: EdgeInsets.zero,
        backgroundColor: Colors.transparent,
        elevation: 0,
        duration: const Duration(seconds: 4),
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF2E1A1A),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.red.shade700, width: 1),
            boxShadow: [
              BoxShadow(color: Colors.red.withOpacity(0.2), blurRadius: 12, offset: const Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: Colors.red.shade700, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14))),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = context.watch<CurrencyProvider>().symbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0A0F1E) : const Color(0xFFF5F7FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Budget Limits',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: isDark ? Colors.white : const Color(0xFF1A1D2E),
          ),
        ),
        iconTheme: IconThemeData(color: isDark ? Colors.white : const Color(0xFF1A1D2E)),
      ),
      body: Consumer<BudgetService>(
        builder: (context, budgetService, _) {
          if (budgetService.isLoading) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: const Color(0xFF6366F1)),
                  const SizedBox(height: 16),
                  Text('Loading budgets...', style: TextStyle(color: isDark ? Colors.white54 : Colors.black45)),
                ],
              ),
            );
          }

          if (budgetService.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.red),
                    ),
                    const SizedBox(height: 16),
                    Text('Something went wrong', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: isDark ? Colors.white : Colors.black87)),
                    const SizedBox(height: 8),
                    Text(budgetService.error!, textAlign: TextAlign.center, style: TextStyle(color: isDark ? Colors.white54 : Colors.black45)),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => budgetService.fetchBudgets(widget.email),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try Again', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeader(title: 'Overall Budget', icon: Icons.account_balance_wallet_rounded, isDark: isDark),
                const SizedBox(height: 12),
                if (budgetService.overallBudget != null && budgetService.overallBudget!.id != null)
                  _buildBudgetCard(
                    budget: budgetService.overallBudget!,
                    currency: currency,
                    isDark: isDark,
                    onEdit: () => _showEditBudgetDialog(context: context, budget: budgetService.overallBudget!, currency: currency, isDark: isDark),
                    onDelete: () => _showDeleteConfirmation(context: context, budget: budgetService.overallBudget!, isDark: isDark),
                  )
                else
                  _AddBudgetPlaceholder(
                    label: 'Set Overall Budget',
                    isDark: isDark,
                    onTap: () => _showCreateBudgetDialog(context: context, email: widget.email, currency: currency, isDark: isDark),
                  ),

                const SizedBox(height: 32),

                _SectionHeader(title: 'Category Budgets', icon: Icons.grid_view_rounded, isDark: isDark),
                const SizedBox(height: 12),

                if (budgetService.categoryBudgets.isEmpty)
                  _AddBudgetPlaceholder(
                    label: 'Add Category Budget',
                    isDark: isDark,
                    onTap: () => _showCreateCategoryBudgetDialog(context: context, email: widget.email, currency: currency, isDark: isDark),
                  )
                else ...[
                  ...budgetService.categoryBudgets.values.map((budget) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildBudgetCard(
                      budget: budget,
                      currency: currency,
                      isDark: isDark,
                      onEdit: () => _showEditBudgetDialog(context: context, budget: budget, currency: currency, isDark: isDark),
                      onDelete: () => _showDeleteConfirmation(context: context, budget: budget, isDark: isDark),
                    ),
                  )),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _showCreateCategoryBudgetDialog(context: context, email: widget.email, currency: currency, isDark: isDark),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF6366F1),
                        side: const BorderSide(color: Color(0xFF6366F1)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Category Budget', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBudgetCard({
    required BudgetModel budget,
    required String currency,
    required bool isDark,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    final percent = (budget.percentageUsed / 100).clamp(0.0, 1.0);
    final Color progressColor = budget.isExceeded
        ? Colors.red
        : budget.isNearLimit
            ? Colors.orange
            : const Color(0xFF22C55E);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131C32) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: budget.isExceeded
              ? Colors.red.withOpacity(0.4)
              : budget.isNearLimit
                  ? Colors.orange.withOpacity(0.4)
                  : (isDark ? Colors.white10 : Colors.black.withOpacity(0.06)),
          width: budget.isExceeded || budget.isNearLimit ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: budget.isExceeded
                ? Colors.red.withOpacity(0.08)
                : (isDark ? Colors.black26 : Colors.black.withOpacity(0.05)),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: progressColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    budget.category == null ? Icons.account_balance_wallet_rounded : Icons.label_rounded,
                    color: progressColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        budget.budgetType,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF1A1D2E),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          budget.periodLabel,
                          style: const TextStyle(fontSize: 11, color: Color(0xFF6366F1), fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton(
                  icon: Icon(Icons.more_vert_rounded, color: isDark ? Colors.white38 : Colors.black38),
                  color: isDark ? const Color(0xFF1E2940) : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      onTap: onEdit,
                      child: Row(children: [
                        Icon(Icons.edit_rounded, size: 18, color: const Color(0xFF6366F1)),
                        const SizedBox(width: 10),
                        const Text('Edit', style: TextStyle(fontWeight: FontWeight.w600)),
                      ]),
                    ),
                    PopupMenuItem(
                      onTap: onDelete,
                      child: Row(children: [
                        const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
                        const SizedBox(width: 10),
                        const Text('Delete', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${budget.percentageUsed.toStringAsFixed(1)}% used',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: progressColor),
                ),
                Text(
                  '$currency${(budget.spent ?? 0).toStringAsFixed(2)} / $currency${(budget.limitAmount ?? 0).toStringAsFixed(2)}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.white54 : Colors.black45),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: percent,
                minHeight: 10,
                backgroundColor: isDark ? Colors.white10 : Colors.black.withOpacity(0.07),
                valueColor: AlwaysStoppedAnimation(progressColor),
              ),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                if (!budget.isExceeded) ...[
                  Icon(Icons.savings_rounded, size: 16, color: const Color(0xFF22C55E)),
                  const SizedBox(width: 6),
                  Text(
                    '$currency${budget.remaining.toStringAsFixed(2)} remaining',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF22C55E)),
                  ),
                ] else ...[
                  const Icon(Icons.warning_rounded, size: 16, color: Colors.red),
                  const SizedBox(width: 6),
                  Text(
                    '$currency${(-(budget.remaining)).toStringAsFixed(2)} over budget',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.red),
                  ),
                ],
                const Spacer(),
                if (budget.alertsEnabled == true)
                  Row(
                    children: [
                      Icon(Icons.notifications_active_rounded, size: 14, color: isDark ? Colors.white38 : Colors.black38),
                      const SizedBox(width: 4),
                      Text('Alerts on', style: TextStyle(fontSize: 11, color: isDark ? Colors.white38 : Colors.black38)),
                    ],
                  ),
              ],
            ),

            if (budget.isNearLimit || budget.isExceeded) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: budget.isExceeded ? Colors.red.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: budget.isExceeded ? Colors.red.withOpacity(0.3) : Colors.orange.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      budget.isExceeded ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
                      size: 16,
                      color: budget.isExceeded ? Colors.red : Colors.orange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        budget.isExceeded
                            ? 'Budget exceeded! Consider reviewing your expenses.'
                            : 'Alert threshold (${budget.alertThreshold}%) reached',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: budget.isExceeded ? Colors.red : Colors.orange,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showCreateBudgetDialog({required BuildContext context, required String email, required String currency, required bool isDark}) {
    _showBudgetFormDialog(context: context, title: 'Set Overall Budget', email: email, isNew: true, currency: currency, isDark: isDark);
  }

  void _showCreateCategoryBudgetDialog({required BuildContext context, required String email, required String currency, required bool isDark}) {
    _showBudgetFormDialog(context: context, title: 'Add Category Budget', email: email, isNew: true, isCategory: true, currency: currency, isDark: isDark);
  }

  void _showEditBudgetDialog({required BuildContext context, required BudgetModel budget, required String currency, required bool isDark}) {
    final limitController = TextEditingController(text: budget.limitAmount?.toString() ?? '');
    final alertThresholdController = TextEditingController(text: budget.alertThreshold?.toString() ?? '80');
    bool alertsEnabled = budget.alertsEnabled ?? false;
    String selectedPeriod = budget.period ?? 'monthly';
    final planKey = context.read<ProfileViewModel>().planKey;
    final canUseAlerts = planKey == 'unlimited' || planKey == 'lifetime';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF131C32) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.edit_rounded, color: Color(0xFF6366F1), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Edit ${budget.budgetType} Budget',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1A1D2E))),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedPeriod,
                  dropdownColor: isDark ? const Color(0xFF1E2940) : Colors.white,
                  decoration: InputDecoration(
                    labelText: 'Budget Period',
                    labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.black45),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6366F1))),
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.04) : Colors.black.withOpacity(0.02),
                  ),
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w600),
                  items: const [
                    DropdownMenuItem(value: 'daily', child: Text('Daily')),
                    DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                    DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                  ],
                  onChanged: (v) { if (v != null) setState(() => selectedPeriod = v); },
                ),
                const SizedBox(height: 12),
                _StyledTextField(controller: limitController, label: 'Budget Limit ($currency)', keyboardType: const TextInputType.numberWithOptions(decimal: true), isDark: isDark),
                const SizedBox(height: 12),
                _StyledTextField(controller: alertThresholdController, label: 'Alert Threshold (%)', keyboardType: TextInputType.number, isDark: isDark),
                const SizedBox(height: 12),
                _AlertsToggle(
                  value: alertsEnabled,
                  isDark: isDark,
                  canUseAlerts: canUseAlerts,
                  onChanged: (v) => setState(() => alertsEnabled = v ?? false),
                  onUpgradeTap: () => _showAlertsUpgradeDialog(context, isDark),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: isDark ? Colors.white54 : Colors.black45))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () async {
                final limit = double.tryParse(limitController.text);
                final threshold = int.tryParse(alertThresholdController.text);
                if (!_validateInputs(limit, threshold)) return;
                try {
                  await context.read<BudgetService>().updateBudget(
                    budgetId: budget.id!,
                    limitAmount: limit,
                    alertThreshold: threshold,
                    alertsEnabled: canUseAlerts ? alertsEnabled : false,
                    period: selectedPeriod,
                  );
                  if (mounted) {
                    Navigator.pop(context);
                    _showSuccess('Budget updated successfully');
                  }
                } catch (e) {
                  if (mounted) _handleBudgetError(context, e.toString(), null, selectedPeriod, isDark);
                }
              },
              child: const Text('Update', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  void _showBudgetFormDialog({
    required BuildContext context,
    required String title,
    required String email,
    required bool isNew,
    required String currency,
    required bool isDark,
    bool isCategory = false,
  }) {
    final limitController = TextEditingController();
    final alertThresholdController = TextEditingController(text: '80');
    String selectedCategory = '';
    String selectedPeriod = 'monthly';
    bool alertsEnabled = false;
    final planKey = context.read<ProfileViewModel>().planKey;
    final canUseAlerts = planKey == 'unlimited' || planKey == 'lifetime';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF131C32) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.add_chart_rounded, color: Color(0xFF6366F1), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1A1D2E)))),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedPeriod,
                  dropdownColor: isDark ? const Color(0xFF1E2940) : Colors.white,
                  decoration: InputDecoration(
                    labelText: 'Budget Period',
                    labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.black45),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6366F1))),
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.04) : Colors.black.withOpacity(0.02),
                  ),
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w600),
                  items: const [
                    DropdownMenuItem(value: 'daily', child: Text('Daily')),
                    DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                    DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                  ],
                  onChanged: (v) { if (v != null) setState(() => selectedPeriod = v); },
                ),
                const SizedBox(height: 12),

                if (isCategory)
                  ChangeNotifierProvider(
                    create: (_) => AddTransactionViewModel()..fetchCategories(),
                    child: Consumer<AddTransactionViewModel>(
                      builder: (context, catVm, _) {
                        if (catVm.isBusy) return const SizedBox(height: 50, child: Center(child: CircularProgressIndicator(color: Color(0xFF6366F1))));
                        return SizedBox(
                          height: 50,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: () async {
                                    final result = await showModalBottomSheet<bool>(context: context, builder: (context) => const AddNewCategories());
                                    if (result == true) await catVm.fetchCategories();
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.5)),
                                    ),
                                    child: const Row(children: [Icon(Icons.add_rounded, size: 16, color: Color(0xFF6366F1)), SizedBox(width: 4), Text('Add', style: TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.w700))]),
                                  ),
                                ),
                                ...catVm.categories.map((cat) {
                                  final isSel = selectedCategory == cat.title;
                                  return GestureDetector(
                                    onTap: () => setState(() => selectedCategory = cat.title),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: isSel ? const Color(0xFF6366F1) : (isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(children: [
                                        Text(cat.emoji ?? '📁', style: const TextStyle(fontSize: 16)),
                                        const SizedBox(width: 6),
                                        Text(cat.title ?? '', style: TextStyle(color: isSel ? Colors.white : (isDark ? Colors.white70 : Colors.black87), fontWeight: FontWeight.w700, fontSize: 13)),
                                      ]),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                if (isCategory) const SizedBox(height: 12),

                _StyledTextField(controller: limitController, label: 'Budget Limit ($currency)', keyboardType: const TextInputType.numberWithOptions(decimal: true), isDark: isDark),
                const SizedBox(height: 12),
                _StyledTextField(controller: alertThresholdController, label: 'Alert Threshold (%)', keyboardType: TextInputType.number, isDark: isDark),
                const SizedBox(height: 12),
                _AlertsToggle(
                  value: alertsEnabled,
                  isDark: isDark,
                  canUseAlerts: canUseAlerts,
                  onChanged: (v) => setState(() => alertsEnabled = v ?? false),
                  onUpgradeTap: () => _showAlertsUpgradeDialog(context, isDark),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: isDark ? Colors.white54 : Colors.black45))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () async {
                final limit = double.tryParse(limitController.text);
                final threshold = int.tryParse(alertThresholdController.text);
                if (!_validateInputs(limit, threshold)) return;
                if (isCategory && selectedCategory.isEmpty) {
                  _showValidationDialog(context, 'Category Required', 'Please select a category for this budget.', isDark);
                  return;
                }
                try {
                  await context.read<BudgetService>().createBudget(
                    email: email,
                    limitAmount: limit!,
                    period: selectedPeriod,
                    category: isCategory ? selectedCategory : null,
                    alertThreshold: threshold!,
                    alertsEnabled: canUseAlerts ? alertsEnabled : false,
                  );
                  if (mounted) {
                    Navigator.pop(context);
                    _showSuccess('Budget created successfully 🎉');
                  }
                } catch (e) {
                  if (mounted) _handleBudgetError(context, e.toString(), isCategory ? selectedCategory : null, selectedPeriod, isDark);
                }
              },
              child: const Text('Create', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation({required BuildContext context, required BudgetModel budget, required bool isDark}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF131C32) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
            ),
            const SizedBox(width: 12),
            const Text('Delete Budget', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ],
        ),
        content: Text(
          'Are you sure you want to delete the ${budget.budgetType} budget? This cannot be undone.',
          style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, height: 1.5),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: isDark ? Colors.white54 : Colors.black45))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              try {
                await context.read<BudgetService>().deleteBudget(budget.id!, widget.email);
                if (mounted) {
                  Navigator.pop(context);
                  _showSuccess('Budget deleted');
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(context);
                  _showError('Delete failed: ${e.toString()}');
                }
              }
            },
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showAlertsUpgradeDialog(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF131C32) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.amber.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 22),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Lifetime Plan Required', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        content: Text(
          'Budget alerts are available exclusively on the Lifetime plan. Upgrade to get notified when you\'re nearing your spending limits.',
          style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Maybe later', style: TextStyle(color: isDark ? Colors.white54 : Colors.black45)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PremiumPage(userEmail: context.read<ProfileViewModel>().email),
                ),
              );
            },
            child: const Text('Upgrade Now', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  bool _validateInputs(double? limit, int? threshold) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (limit == null || limit <= 0) {
      _showValidationDialog(context, 'Invalid Amount', 'Please enter a valid budget limit greater than 0.', isDark);
      return false;
    }
    if (threshold == null || threshold < 1 || threshold > 100) {
      _showValidationDialog(context, 'Invalid Threshold', 'Alert threshold must be between 1 and 100.', isDark);
      return false;
    }
    return true;
  }

  void _showValidationDialog(BuildContext context, String title, String message, bool isDark) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF131C32) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
          const SizedBox(width: 10),
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        ]),
        content: Text(message, style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, height: 1.5)),
        actions: [ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          onPressed: () => Navigator.pop(context),
          child: const Text('OK', style: TextStyle(fontWeight: FontWeight.w700)),
        )],
      ),
    );
  }

  void _handleBudgetError(BuildContext context, String error, String? category, String period, bool isDark) {
    if (error.contains('upgrade') || error.contains('UPGRADE_REQUIRED') || error.contains('402')) {
      Navigator.pop(context);
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF131C32) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(children: [
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.amber.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 22)),
            const SizedBox(width: 12),
            const Expanded(child: Text('Premium Feature', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          ]),
          content: Text(
            'Budget alerts are a Premium feature.\n\nYour budget was created without alerts enabled. Upgrade to Premium to enable spending alerts.',
            style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, height: 1.5),
          ),
          actions: [ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(fontWeight: FontWeight.w700)),
          )],
        ),
      );
      return;
    }

    if (error.contains('already exists') || error.contains('DUPLICATE')) {
      final periodLabel = period == 'daily' ? 'Daily' : period == 'weekly' ? 'Weekly' : 'Monthly';
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF131C32) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(children: [
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.copy_rounded, color: Colors.orange, size: 22)),
            const SizedBox(width: 12),
            const Expanded(child: Text('Already Exists', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          ]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'A $periodLabel budget for "${category ?? 'overall'}" already exists for this period.',
                style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, height: 1.5),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.blue.withOpacity(0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.blue.withOpacity(0.2))),
                child: Row(children: [
                  Icon(Icons.lightbulb_outline_rounded, size: 16, color: Colors.blue.shade400),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Try editing the existing budget instead.', style: TextStyle(fontSize: 12, color: Colors.blue.shade400, height: 1.4))),
                ]),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: isDark ? Colors.white54 : Colors.black45))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () {
                Navigator.pop(context);
                context.read<BudgetService>().fetchBudgets(widget.email);
              },
              child: const Text('View Existing', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
      return;
    }

    _showError(error.replaceAll('Exception: ', ''));
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isDark;
  const _SectionHeader({required this.title, required this.icon, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF6366F1)),
        const SizedBox(width: 8),
        Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1A1D2E))),
      ],
    );
  }
}

class _AddBudgetPlaceholder extends StatelessWidget {
  final String label;
  final bool isDark;
  final VoidCallback onTap;
  const _AddBudgetPlaceholder({required this.label, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF131C32) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.3), width: 1.5),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.add_rounded, size: 28, color: Color(0xFF6366F1)),
            ),
            const SizedBox(height: 10),
            Text(label, style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.w700, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

class _StyledTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType keyboardType;
  final bool isDark;
  const _StyledTextField({required this.controller, required this.label, required this.keyboardType, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.black45),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2)),
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.04) : Colors.black.withOpacity(0.02),
      ),
    );
  }
}

class _AlertsToggle extends StatelessWidget {
  final bool value;
  final bool isDark;
  final bool canUseAlerts;
  final ValueChanged<bool?> onChanged;
  final VoidCallback onUpgradeTap;

  const _AlertsToggle({
    required this.value,
    required this.isDark,
    required this.canUseAlerts,
    required this.onChanged,
    required this.onUpgradeTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: canUseAlerts ? null : onUpgradeTap,
      child: AbsorbPointer(
        absorbing: !canUseAlerts,
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.04) : Colors.black.withOpacity(0.02),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
          ),
          child: CheckboxListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    'Enable Alerts',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: canUseAlerts
                          ? (isDark ? Colors.white : Colors.black87)
                          : (isDark ? Colors.white38 : Colors.black38),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.amber.withOpacity(0.4)),
                  ),
                  child: const Text('Lifetime', style: TextStyle(fontSize: 10, color: Colors.amber, fontWeight: FontWeight.w800)),
                ),
                if (!canUseAlerts) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.lock_outline_rounded, size: 14, color: Colors.amber),
                ],
              ],
            ),
            subtitle: Text(
              canUseAlerts
                  ? 'Get notified when nearing budget limits'
                  : 'Upgrade to Lifetime to enable alerts',
              style: TextStyle(
                fontSize: 11,
                color: canUseAlerts
                    ? (isDark ? Colors.white38 : Colors.black38)
                    : Colors.amber.withOpacity(0.7),
              ),
            ),
            value: canUseAlerts ? value : false,
            activeColor: const Color(0xFF6366F1),
            onChanged: canUseAlerts ? onChanged : null,
          ),
        ),
      ),
    );
  }
}