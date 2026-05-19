import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/screen/subscription/view/premium_page.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/services/currency_service.dart';
import 'package:spensr/theme/app_theme_manager.dart';

class TransactionReportView extends StatefulWidget {
  const TransactionReportView({super.key});

  @override
  State<TransactionReportView> createState() => _TransactionReportViewState();
}

class _TransactionReportViewState extends State<TransactionReportView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String selectedFilter = "All";
  DateTime startDate    = DateTime.now().subtract(const Duration(days: 7));
  DateTime endDate      = DateTime.now();
  bool _isExporting     = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<GetTransactionViewModel>(context, listen: false)
          .getSyncedTransactions();
    });
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase().trim()) {
      case 'education': return const Color(0xFF43A047);
      case 'food':      return const Color(0xFF1E88E5);
      case 'work':      return const Color(0xFF5E35B1);
      case 'shopping':  return const Color(0xFFE91E63);
      case 'health':    return const Color(0xFFF44336);
      case 'transport': return Colors.orangeAccent;
      default:          return const Color(0xFFFB8C00);
    }
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? startDate : endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        if (isStartDate) startDate = picked; else endDate = picked;
      });
    }
  }

  Future<int> _getAndroidSdkInt() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      final android    = await deviceInfo.androidInfo;
      return android.version.sdkInt;
    } catch (_) {
      return 30;
    }
  }

  Future<bool> _requestStoragePermission() async {
    final sdk = await _getAndroidSdkInt();

    if (sdk >= 30) {
      final status = await Permission.manageExternalStorage.request();
      if (!status.isGranted) {
        if (!mounted) return false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Please allow "All files access" in Settings.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
        await openAppSettings();
        return false;
      }
      return true;
    } else if (sdk >= 29) {
      return true;
    } else {
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        if (!mounted) return false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Storage permission denied.'),
            backgroundColor: Colors.red,
          ),
        );
        return false;
      }
      return true;
    }
  }

  Future<void> _exportFilteredToCsv(List<dynamic> filteredList) async {
    if (filteredList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No transactions to export.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isExporting = true);
    try {
      if (Platform.isAndroid) {
        final granted = await _requestStoragePermission();
        if (!granted) return;
      }

      final buffer = StringBuffer();
      buffer.writeln('Date,Title,Category,Amount,Type');
      for (final t in filteredList) {
        final date     = DateFormat('yyyy-MM-dd HH:mm').format(t.createdAt ?? DateTime.now());
        final title    = (t.title ?? 'Untitled').replaceAll(',', ' ');
        final category = (t.category ?? 'Other').replaceAll(',', ' ');
        final amount   = (t.amount ?? 0.0).toStringAsFixed(2);
        final type     = (t.isIncome ?? false) ? 'Income' : 'Expense';
        buffer.writeln('$date,$title,$category,$amount,$type');
      }

      final downloadsDir = Directory('/storage/emulated/0/Download');
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      final filename = 'report-${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv';
      final file     = File('${downloadsDir.path}/$filename');
      await file.writeAsString(buffer.toString());

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Saved to Downloads/$filename'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _showUpgradeDialog(BuildContext context) {
    final isDark = context.read<AppThemeManager>().isDark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF0A1633) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.workspace_premium, color: Colors.amber, size: 22),
            const SizedBox(width: 8),
            Text(
              'Lifetime Plan Required',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          'CSV export is available exclusively on the Lifetime plan. Upgrade to unlock unlimited exports and all premium features.',
          style: TextStyle(
            color: isDark ? Colors.white60 : Colors.black54,
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Maybe later'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PremiumPage(
                    userEmail: context.read<ProfileViewModel>().email,
                  ),
                ),
              );
            },
            child: const Text(
              'Upgrade Now',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark          = context.watch<AppThemeManager>().isDark;
    final currency        = context.watch<CurrencyProvider>().symbol;
    final planKey         = context.watch<ProfileViewModel>().planKey;
    final canExport       = planKey == 'unlimited' || planKey == 'lifetime';

    final bgColor         = isDark ? const Color(0xFF07132E) : const Color(0xFFF0F4FF);
    final headerColor     = isDark ? Colors.white             : const Color(0xFF1A1D23);
    final subColor        = isDark ? Colors.white60           : Colors.black45;
    final cardColor       = isDark ? const Color(0xFF131C32)  : Colors.white;
    final filterUnselBG   = isDark ? Colors.white10           : Colors.black.withValues(alpha: 0.05);
    final filterUnselText = isDark ? Colors.white38           : Colors.black38;
    final tabDivider      = isDark ? Colors.white12           : Colors.black12;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Consumer<GetTransactionViewModel>(
          builder: (context, viewModel, child) {
            final filteredList = viewModel.transactions.where((t) {
              final tDate = DateTime(
                  t.createdAt!.year, t.createdAt!.month, t.createdAt!.day);
              final sDate = DateTime(startDate.year, startDate.month, startDate.day);
              final eDate = DateTime(endDate.year, endDate.month, endDate.day);
              final matchesDate = tDate.isAtSameMomentAs(sDate) ||
                  tDate.isAtSameMomentAs(eDate) ||
                  (tDate.isAfter(sDate) && tDate.isBefore(eDate));
              if (!matchesDate) return false;
              if (selectedFilter == "All") return true;
              return (selectedFilter == "Income"
                  ? (t.isIncome ?? false)
                  : !(t.isIncome ?? false));
            }).toList();

            Map<String, double> categoryData = {};
            double totalInTab = 0;
            for (var t in filteredList) {
              double amount = t.amount ?? 0.0;
              totalInTab += amount;
              String cat = (t.category ?? 'Other').trim();
              categoryData[cat] = (categoryData[cat] ?? 0.0) + amount;
            }

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Report',
                          style: TextStyle(
                              color: headerColor,
                              fontSize: 24,
                              fontWeight: FontWeight.bold)),
                      GestureDetector(
                        onTap: _isExporting
                            ? null
                            : canExport
                                ? () => _exportFilteredToCsv(filteredList)
                                : () => _showUpgradeDialog(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: canExport
                                ? const Color(0xFF6366F1).withValues(alpha: 0.15)
                                : Colors.grey.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: canExport
                                  ? const Color(0xFF6366F1).withValues(alpha: 0.3)
                                  : Colors.grey.withValues(alpha: 0.4),
                            ),
                          ),
                          child: _isExporting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Color(0xFF6366F1)),
                                )
                              : Icon(
                                  Icons.download_rounded,
                                  color: canExport
                                      ? const Color(0xFF6366F1)
                                      : Colors.grey,
                                  size: 18,
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  _buildTypeFilters(filterUnselBG, filterUnselText),
                  const SizedBox(height: 20),
                  Text('Custom Range',
                      style: TextStyle(
                          color: subColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  _buildDatePickerRow(cardColor, headerColor, subColor),
                  const SizedBox(height: 20),
                  Container(
                    height: 45,
                    decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: tabDivider))),
                    child: TabBar(
                      controller: _tabController,
                      indicatorColor: const Color(0xFF00D1FF),
                      labelColor: headerColor,
                      unselectedLabelColor: subColor,
                      dividerColor: Colors.transparent,
                      tabs: const [
                        Tab(text: 'Transactions'),
                        Tab(text: 'Visuals'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildSpendingList(filteredList, headerColor, subColor, currency),
                        _buildCategoryChart(categoryData, totalInTab, headerColor, subColor, currency),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSpendingList(
      List<dynamic> list, Color textColor, Color subColor, String currency) {
    if (list.isEmpty) {
      return Center(
          child: Text("No records found", style: TextStyle(color: subColor)));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 15),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final t        = list[index];
        final isIncome = t.isIncome ?? false;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: textColor.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              _getCategoryEmoji(
                  t.category ?? "General",
                  _getCategoryColor(t.category ?? "General")),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.title ?? "Untitled",
                        style: TextStyle(
                            color: textColor, fontWeight: FontWeight.bold)),
                    Text(
                        DateFormat('MMM dd, hh:mm a')
                            .format(t.createdAt ?? DateTime.now()),
                        style: TextStyle(color: subColor, fontSize: 11)),
                  ],
                ),
              ),
              Text(
                "${isIncome ? '+' : '-'}$currency${(t.amount ?? 0.0).toStringAsFixed(2)}",
                style: TextStyle(
                    color: isIncome ? Colors.greenAccent : Colors.redAccent,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryChart(Map<String, double> data, double total,
      Color textColor, Color subColor, String currency) {
    if (data.isEmpty) {
      return Center(
          child: Text("No data to visualize",
              style: TextStyle(color: subColor)));
    }
    return Column(
      children: [
        const SizedBox(height: 20),
        SizedBox(
          height: 180,
          child: PieChart(PieChartData(
            sectionsSpace: 4,
            centerSpaceRadius: 40,
            sections: data.entries
                .map((e) => PieChartSectionData(
                    color: _getCategoryColor(e.key),
                    value: e.value,
                    radius: 20,
                    showTitle: false))
                .toList(),
          )),
        ),
        const SizedBox(height: 20),
        Expanded(
          child: ListView(
            children: data.entries
                .map((e) => _ReportCategoryRow(
                      label:     e.key,
                      amount:    "$currency${e.value.toStringAsFixed(2)}",
                      percent:   "${(e.value / total * 100).toStringAsFixed(1)}%",
                      color:     _getCategoryColor(e.key),
                      textColor: textColor,
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _getCategoryEmoji(String name, Color color) {
    String emoji = "💰";
    if (name.toLowerCase().contains('food'))           emoji = "🍕";
    else if (name.toLowerCase().contains('transport')) emoji = "🚗";
    else if (name.toLowerCase().contains('shopping'))  emoji = "🛍️";
    return Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8)),
      alignment: Alignment.center,
      child: Text(emoji, style: const TextStyle(fontSize: 20)),
    );
  }

  Widget _buildTypeFilters(Color unselBG, Color unselText) {
    return Row(
      children: ["All", "Expense", "Income"].map((type) {
        final isSelected = selectedFilter == type;
        return GestureDetector(
          onTap: () => setState(() => selectedFilter = type),
          child: Container(
            margin: const EdgeInsets.only(right: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF6366F1) : unselBG,
                borderRadius: BorderRadius.circular(20)),
            child: Text(type,
                style: TextStyle(
                    color: isSelected ? Colors.white : unselText,
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDatePickerRow(
      Color cardColor, Color textColor, Color subColor) {
    final df = DateFormat('dd MMM, yyyy');
    return Row(
      children: [
        _buildDateBox("FROM", df.format(startDate), cardColor, textColor,
            subColor, () => _selectDate(context, true)),
        const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Icon(Icons.arrow_forward, size: 14, color: Colors.blueAccent)),
        _buildDateBox("TO", df.format(endDate), cardColor, textColor,
            subColor, () => _selectDate(context, false)),
      ],
    );
  }

  Widget _buildDateBox(String label, String date, Color cardColor,
      Color textColor, Color subColor, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: subColor.withValues(alpha: 0.1))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      color: subColor,
                      fontSize: 9,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(date,
                  style: TextStyle(
                      color: textColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportCategoryRow extends StatelessWidget {
  final String label, amount, percent;
  final Color color, textColor;

  const _ReportCategoryRow({
    required this.label,
    required this.amount,
    required this.percent,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
              width: 10, height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 12),
          Text(label,
              style: TextStyle(
                  color: textColor.withValues(alpha: 0.7), fontSize: 13)),
          const Spacer(),
          Text(amount,
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
          const SizedBox(width: 10),
          Text(percent,
              style: const TextStyle(
                  color: Colors.blueAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}