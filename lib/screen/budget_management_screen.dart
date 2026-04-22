import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/services/budget_service.dart';
import 'package:spensr/screen/text_transaction/viewmodel/budget_model.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';
import 'package:spensr/screen/category/view/add_new_categories.dart';

class BudgetManagementScreen extends StatefulWidget {
  final String email;

  const BudgetManagementScreen({
    Key? key,
    required this.email,
  }) : super(key: key);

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget Limits'),
        centerTitle: true,
        elevation: 0,
      ),
      body: Consumer<BudgetService>(
        builder: (context, budgetService, _) {
          if (budgetService.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (budgetService.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Error: ${budgetService.error}'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        budgetService.fetchBudgets(widget.email);
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Overall Budget',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (budgetService.overallBudget != null &&
                    budgetService.overallBudget!.id != null)
                  _buildBudgetCard(
                    budget: budgetService.overallBudget!,
                    onEdit: () => _showEditBudgetDialog(
                      context: context,
                      budget: budgetService.overallBudget!,
                    ),
                    onDelete: () => _showDeleteConfirmation(
                      context: context,
                      budget: budgetService.overallBudget!,
                    ),
                  )
                else
                  GestureDetector(
                    onTap: () => _showCreateBudgetDialog(
                      context: context,
                      email: widget.email,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.add, size: 32, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('Set Overall Budget',
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 32),
                const Text(
                  'Category Budgets',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (budgetService.categoryBudgets.isEmpty)
                  GestureDetector(
                    onTap: () => _showCreateCategoryBudgetDialog(
                      context: context,
                      email: widget.email,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.add, size: 32, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('Add Category Budget',
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      ...budgetService.categoryBudgets.values
                          .map((BudgetModel budget) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildBudgetCard(
                            budget: budget,
                            onEdit: () => _showEditBudgetDialog(
                              context: context,
                              budget: budget,
                            ),
                            onDelete: () => _showDeleteConfirmation(
                              context: context,
                              budget: budget,
                            ),
                          ),
                        );
                      }).toList(),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _showCreateCategoryBudgetDialog(
                            context: context,
                            email: widget.email,
                          ),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Category Budget'),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBudgetCard({
    required BudgetModel budget,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        budget.budgetType,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          budget.periodLabel,
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton(
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      onTap: onEdit,
                      child: const Row(children: [
                        Icon(Icons.edit, size: 18),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ]),
                    ),
                    PopupMenuItem(
                      onTap: onDelete,
                      child: const Row(children: [
                        Icon(Icons.delete, size: 18, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Delete', style: TextStyle(color: Colors.red)),
                      ]),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: budget.percentageUsed / 100,
                minHeight: 8,
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation(
                  budget.isExceeded
                      ? Colors.red
                      : budget.isNearLimit
                          ? Colors.orange
                          : Colors.green,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rs. ${(budget.spent ?? 0).toStringAsFixed(2)} / Rs. ${(budget.limitAmount ?? 0).toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      '${budget.percentageUsed.toStringAsFixed(1)}% used',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
                if (!budget.isExceeded)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Rs. ${budget.remaining.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.green),
                      ),
                      Text('remaining',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[600])),
                    ],
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Rs. ${(-(budget.remaining)).toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.red),
                      ),
                      Text('over budget',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[600])),
                    ],
                  ),
              ],
            ),
            if (budget.isNearLimit) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  border: Border.all(color: Colors.orange[300]!),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Alert threshold (${budget.alertThreshold}%) reached',
                  style: TextStyle(fontSize: 12, color: Colors.orange[900]),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showCreateBudgetDialog({
    required BuildContext context,
    required String email,
  }) {
    _showBudgetFormDialog(
      context: context,
      title: 'Set Overall Budget',
      email: email,
      isNew: true,
    );
  }

  void _showCreateCategoryBudgetDialog({
    required BuildContext context,
    required String email,
  }) {
    _showBudgetFormDialog(
      context: context,
      title: 'Add Category Budget',
      email: email,
      isNew: true,
      isCategory: true,
    );
  }

  void _showEditBudgetDialog({
    required BuildContext context,
    required BudgetModel budget,
  }) {
    final limitController =
        TextEditingController(text: budget.limitAmount?.toString() ?? '');
    final alertThresholdController = TextEditingController(
        text: budget.alertThreshold?.toString() ?? '80');
    bool alertsEnabled = budget.alertsEnabled ?? true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Edit ${budget.budgetType} Budget'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: limitController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Budget Limit (Rs.)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: alertThresholdController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Alert Threshold (%)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  title: const Text('Enable Alerts'),
                  value: alertsEnabled,
                  onChanged: (value) {
                    setState(() => alertsEnabled = value ?? true);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final limit = double.tryParse(limitController.text);
                final threshold =
                    int.tryParse(alertThresholdController.text);

                if (limit == null || limit <= 0) {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Row(
                        children: [
                          const Icon(Icons.warning_amber, color: Colors.orange, size: 28),
                          const SizedBox(width: 12),
                          const Text('Invalid Budget Limit'),
                        ],
                      ),
                      content: const Text('Please enter a valid budget limit amount greater than 0.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                  return;
                }
                if (threshold == null ||
                    threshold < 1 ||
                    threshold > 100) {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Row(
                        children: [
                          const Icon(Icons.warning_amber, color: Colors.orange, size: 28),
                          const SizedBox(width: 12),
                          const Text('Invalid Alert Threshold'),
                        ],
                      ),
                      content: const Text('Alert threshold must be a percentage between 1 and 100.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                  return;
                }

                try {
                  await context.read<BudgetService>().updateBudget(
                        budgetId: budget.id!,
                        limitAmount: limit,
                        alertThreshold: threshold,
                        alertsEnabled: alertsEnabled,
                      );
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Budget updated successfully')));
                  }
                } catch (e) {
                  if (mounted) {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        title: Row(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red, size: 28),
                            const SizedBox(width: 12),
                            const Text('Update Failed'),
                          ],
                        ),
                        content: Text(e.toString()),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    );
                  }
                }
              },
              child: const Text('Update'),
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
    bool isCategory = false,
  }) {
    final limitController = TextEditingController();
    final alertThresholdController = TextEditingController(text: '80');
    String selectedCategory = '';
    String selectedPeriod = 'monthly';
    bool alertsEnabled = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Period Selection Dropdown
                DropdownButtonFormField<String>(
                  value: selectedPeriod,
                  decoration: const InputDecoration(
                    labelText: 'Budget Period',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'daily', child: Text('Daily')),
                    DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                    DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedPeriod = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                // ✅ FIX: replaced ListView.builder with SingleChildScrollView + Row
                // ListView inside AlertDialog caused:
                // "RenderViewport does not support returning intrinsic dimensions"
                if (isCategory)
                  ChangeNotifierProvider(
                    create: (_) =>
                        AddTransactionViewModel()..fetchCategories(),
                    child: Consumer<AddTransactionViewModel>(
                      builder: (context, catVm, _) {
                        if (catVm.isBusy) {
                          return const SizedBox(
                            height: 50,
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        return SizedBox(
                          height: 50,
                          child: SingleChildScrollView(
                            // ✅ Row-based horizontal scroll — no ListView
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                // Add new category button
                                GestureDetector(
                                  onTap: () async {
                                    final result =
                                        await showModalBottomSheet<bool>(
                                      context: context,
                                      builder: (context) =>
                                          const AddNewCategories(),
                                    );
                                    if (result == true) {
                                      await catVm.fetchCategories();
                                    }
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(right: 12),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          BorderRadius.circular(16),
                                      border: Border.all(
                                          color: Colors.grey.shade300),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.add_rounded, size: 20),
                                        SizedBox(width: 4),
                                        Text('Add'),
                                      ],
                                    ),
                                  ),
                                ),
                                // Category chips
                                ...catVm.categories.map((category) {
                                  final isSelected =
                                      selectedCategory == category.title;
                                  return GestureDetector(
                                    onTap: () => setState(
                                        () => selectedCategory =
                                            category.title),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                          milliseconds: 250),
                                      margin:
                                          const EdgeInsets.only(right: 12),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? Theme.of(context).primaryColor
                                            : Colors.grey[200],
                                        borderRadius:
                                            BorderRadius.circular(16),
                                      ),
                                      child: Row(
                                        children: [
                                          Text(category.emoji ?? '📁',
                                              style: const TextStyle(
                                                  fontSize: 18)),
                                          const SizedBox(width: 8),
                                          Text(
                                            category.title ?? '',
                                            style: TextStyle(
                                              color: isSelected
                                                  ? Colors.white
                                                  : Colors.black,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: limitController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Budget Limit (Rs.)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: alertThresholdController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Alert Threshold (%)',
                    hintText: '80',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  title: const Text('Enable Alerts'),
                  value: alertsEnabled,
                  onChanged: (value) {
                    setState(() => alertsEnabled = value ?? true);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final limit = double.tryParse(limitController.text);
                final threshold =
                    int.tryParse(alertThresholdController.text);

                if (limit == null || limit <= 0) {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Row(
                        children: [
                          const Icon(Icons.warning_amber, color: Colors.orange, size: 28),
                          const SizedBox(width: 12),
                          const Text('Invalid Budget Limit'),
                        ],
                      ),
                      content: const Text('Please enter a valid budget limit amount greater than 0.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                  return;
                }
                if (threshold == null ||
                    threshold < 1 ||
                    threshold > 100) {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Row(
                        children: [
                          const Icon(Icons.warning_amber, color: Colors.orange, size: 28),
                          const SizedBox(width: 12),
                          const Text('Invalid Alert Threshold'),
                        ],
                      ),
                      content: const Text('Alert threshold must be a percentage between 1 and 100.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                  return;
                }
                if (isCategory && selectedCategory.isEmpty) {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Row(
                        children: [
                          const Icon(Icons.warning_amber, color: Colors.orange, size: 28),
                          const SizedBox(width: 12),
                          const Text('Category Required'),
                        ],
                      ),
                      content: const Text('Please select a category for this budget.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                  return;
                }

                try {
                  await context.read<BudgetService>().createBudget(
                        email: email,
                        limitAmount: limit,
                        period: selectedPeriod,
                        category: isCategory ? selectedCategory : null,
                        alertThreshold: threshold,
                        alertsEnabled: alertsEnabled,
                      );
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Budget created successfully')));
                  }
                } catch (e) {
                  if (mounted) {
                    _showErrorDialog(
                      context: context,
                      error: e.toString(),
                      category: isCategory ? selectedCategory : null,
                      period: selectedPeriod,
                    );
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation({
    required BuildContext context,
    required BudgetModel budget,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Budget'),
        content: Text(
            'Are you sure you want to delete the ${budget.budgetType} budget?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await context
                    .read<BudgetService>()
                    .deleteBudget(budget.id!, widget.email);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Budget deleted successfully')));
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(context);
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      title: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red, size: 28),
                          const SizedBox(width: 12),
                          const Text('Delete Failed'),
                        ],
                      ),
                      content: Text(e.toString()),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child:
                const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog({
    required BuildContext context,
    required String error,
    String? category,
    required String period,
  }) {
    // Parse error message to determine the type
    bool isDuplicateBudget = error.contains('already exists');
    
    String title = 'Budget Error';
    String message = error;
    String? suggestion;
    IconData icon = Icons.error_outline;
    Color iconColor = Colors.red;

    if (isDuplicateBudget) {
      title = 'Budget Already Exists';
      final periodLabel = period == 'daily' ? 'Daily' : period == 'weekly' ? 'Weekly' : 'Monthly';
      final budgetType = category == null ? 'overall' : category;
      message = 'A $periodLabel budget already exists for your $budgetType budget.';
      suggestion = 'You can edit the existing budget or create a budget for a different time period.';
      icon = Icons.warning_amber;
      iconColor = Colors.orange;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(title)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
              if (suggestion != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    border: Border.all(color: Colors.blue[200]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lightbulb_outline, 
                        color: Colors.blue[600], 
                        size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          suggestion,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.blue[900],
                            height: 1.4,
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
          if (isDuplicateBudget)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                // Refresh budgets to show existing one
                context.read<BudgetService>().fetchBudgets(widget.email);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
              ),
              child: const Text('View Existing', 
                style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
    );
  }
}