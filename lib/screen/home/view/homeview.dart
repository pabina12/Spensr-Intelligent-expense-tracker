import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/common/ui/spensr_card.dart';
import 'package:spensr/screen/home/view/daily_view.dart';
import 'package:spensr/screen/home/view/monthly_view.dart';
import 'package:spensr/screen/home/view/weekly_view.dart';
import 'package:spensr/screen/home/viewmodel/home_viewmodel.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/services/currency_service.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/theme/app_gradients.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final currency = context.watch<CurrencyProvider>().symbol;
    final homeVm = context.watch<HomeViewModel>();
    final name = context.watch<ProfileViewModel>().name;

    final income = homeVm.getMonthlyIncome(context);
    final expense = homeVm.getMonthlyExpense(context);
    final balance = income - expense;

    return Scaffold(
      backgroundColor: colors.backgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, ${name.isNotEmpty ? name : 'there'}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Have a great day!',
                    style: TextStyle(fontSize: 16, color: colors.disabledText),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: BalanceHeroCard(
                label: 'Total Balance',
                subtitle: 'This month',
                amount:
                    '$currency${balance.toStringAsFixed(2)}',
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colors.isDark ? colors.tileBG : colors.secondaryBG,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  labelColor: Colors.white,
                  unselectedLabelColor: colors.disabledText,
                  indicator: BoxDecoration(
                    gradient: AppGradients.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(child: Text('Daily', style: TextStyle(fontSize: 14))),
                    Tab(child: Text('Weekly', style: TextStyle(fontSize: 14))),
                    Tab(child: Text('Monthly', style: TextStyle(fontSize: 14))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  DailyView(),
                  const WeeklyView(),
                  const MonthlyView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
