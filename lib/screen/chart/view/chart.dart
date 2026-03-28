// import 'package:flutter/material.dart';
// import 'package:fl_chart/fl_chart.dart';
// import 'package:provider/provider.dart';
// import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
// import 'package:spensr/theme/app_theme_manager.dart';

// class ChartView extends StatefulWidget {
//   const ChartView({super.key});

//   @override
//   State<ChartView> createState() => _ChartViewState();
// }

// class _ChartViewState extends State<ChartView> {
//   String selectedInterval = 'Monthly'; 

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       Provider.of<GetTransactionViewModel>(context, listen: false).getSyncedTransactions();
//     });
//   }

//   Color _getCategoryColor(String category) {
//     switch (category.toLowerCase().trim()) {
//       case 'food':      return Colors.orangeAccent;
//       case 'transport': return Colors.blueAccent;
//       case 'work':      return Colors.purpleAccent;
//       case 'education': return Colors.tealAccent;
//       case 'shopping':  return Colors.pinkAccent;
//       case 'health':    return Colors.redAccent;
//       default:          return Colors.blueGrey;
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final themeManager = context.watch<AppThemeManager>();
//     final isDark       = themeManager.isDark;

//     final bgColor       = isDark ? const Color(0xFF07132E) : const Color(0xFFF0F4FF);
//     final headerColor   = isDark ? Colors.white : const Color(0xFF1A1D23);
//     final subColor      = isDark ? Colors.white60 : Colors.black45;
//     final cardColor     = isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white;
//     final cardShadow    = isDark ? <BoxShadow>[] : [const BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2))];

//     return Scaffold(
//       backgroundColor: bgColor,
//       body: SafeArea(
//         child: Consumer<GetTransactionViewModel>(
//           builder: (context, viewModel, child) {
//             double totalIncome  = 0;
//             double totalExpense = 0;
//             Map<String, double> categoryMap = {};

//             // Processing logic for totals and categories
//             for (var t in viewModel.transactions) {
//               final amount = t.amount ?? 0.0;
//               if (t.isIncome ?? false) {
//                 totalIncome += amount;
//               } else {
//                 totalExpense += amount;
//                 String cat = (t.category ?? "Other").trim();
//                 categoryMap[cat] = (categoryMap[cat] ?? 0) + amount;
//               }
//             }

//             return Padding(
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // --- Header with Filter ---
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Text(
//                         'Analysis',
//                         style: TextStyle(color: headerColor, fontSize: 22, fontWeight: FontWeight.bold),
//                       ),
//                       _buildTimeFilter(isDark),
//                     ],
//                   ),
//                   const SizedBox(height: 24),

//                   // --- Pie Chart Section ---
//                   SizedBox(
//                     height: 240,
//                     child: viewModel.isBusy
//                         ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
//                         : categoryMap.isEmpty
//                             ? Center(child: Text("No data for $selectedInterval", style: TextStyle(color: subColor)))
//                             : _PieChart(categoryMap: categoryMap, colorResolver: _getCategoryColor),
//                   ),

//                   const SizedBox(height: 30),

//                   // --- Total Summary ---
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       _SummaryTile(label: 'Incomes', amount: 'Rs. ${totalIncome.toStringAsFixed(2)}', color: Colors.greenAccent, subColor: subColor),
//                       _SummaryTile(label: 'Expenses', amount: 'Rs. ${totalExpense.toStringAsFixed(2)}', color: Colors.redAccent, subColor: subColor),
//                     ],
//                   ),

//                   const SizedBox(height: 30),
//                   Text('BREAKDOWN', style: TextStyle(color: subColor, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
//                   const SizedBox(height: 12),

//                   // --- Category List ---
//                   Expanded(
//                     child: categoryMap.isEmpty 
//                       ? Center(child: Text("No expenses to show", style: TextStyle(color: subColor)))
//                       : ListView(
//                           physics: const BouncingScrollPhysics(),
//                           children: categoryMap.entries.map((entry) {
//                             return _CategoryRow(
//                               title: entry.key,
//                               amount: 'Rs. ${entry.value.toStringAsFixed(2)}',
//                               color: _getCategoryColor(entry.key),
//                               cardColor: cardColor,
//                               cardShadow: cardShadow,
//                               textColor: headerColor,
//                             );
//                           }).toList(),
//                         ),
//                   ),
//                 ],
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }

//   Widget _buildTimeFilter(bool isDark) {
//     return PopupMenuButton<String>(
//       onSelected: (value) => setState(() => selectedInterval = value),
//       initialValue: selectedInterval,
//       color: isDark ? const Color(0xFF1A2644) : Colors.white,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//         decoration: BoxDecoration(
//           color: isDark ? Colors.white10 : Colors.blueAccent,
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: Row(
//           children: [
//             Text(
//               selectedInterval,
//               style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
//             ),
//             const Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.white),
//           ],
//         ),
//       ),
//       itemBuilder: (context) => ['Daily', 'Weekly', 'Monthly']
//           .map((e) => PopupMenuItem(value: e, child: Text(e, style: TextStyle(color: isDark ? Colors.white : Colors.black))))
//           .toList(),
//     );
//   }
// }

// // --- Sub-Widgets ---

// class _PieChart extends StatelessWidget {
//   final Map<String, double> categoryMap;
//   final Color Function(String) colorResolver;

//   const _PieChart({required this.categoryMap, required this.colorResolver});

//   @override
//   Widget build(BuildContext context) {
//     return PieChart(
//       PieChartData(
//         centerSpaceRadius: 50,
//         sectionsSpace: 4,
//         sections: categoryMap.entries.map((entry) {
//           return PieChartSectionData(
//             value: entry.value,
//             color: colorResolver(entry.key),
//             title: entry.key,
//             radius: 65,
//             titleStyle: const TextStyle(
//               color: Colors.white,
//               fontWeight: FontWeight.bold,
//               fontSize: 11,
//               shadows: [Shadow(color: Colors.black45, blurRadius: 4)],
//             ),
//           );
//         }).toList(),
//       ),
//     );
//   }
// }

// class _SummaryTile extends StatelessWidget {
//   final String label, amount;
//   final Color color, subColor;

//   const _SummaryTile({required this.label, required this.amount, required this.color, required this.subColor});

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(label, style: TextStyle(color: subColor, fontSize: 12)),
//         const SizedBox(height: 4),
//         Text(amount, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
//       ],
//     );
//   }
// }

// class _CategoryRow extends StatelessWidget {
//   final String title, amount;
//   final Color color, cardColor, textColor;
//   final List<BoxShadow> cardShadow;

//   const _CategoryRow({
//     required this.title, required this.amount, required this.color,
//     required this.cardColor, required this.cardShadow, required this.textColor
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: cardColor,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: cardShadow,
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 12, height: 12,
//             decoration: BoxDecoration(color: color, shape: BoxShape.circle),
//           ),
//           const SizedBox(width: 16),
//           Expanded(child: Text(title, style: TextStyle(color: textColor, fontWeight: FontWeight.w500))),
//           Text(amount, style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
//         ],
//       ),
//     );
//   }
// }