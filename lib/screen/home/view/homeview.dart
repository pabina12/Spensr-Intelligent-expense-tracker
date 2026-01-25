import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/screen/home/view/daily_view.dart';
import 'package:spensr/screen/home/view/weekly_view.dart';
import 'package:spensr/screen/home/view/monthly_view.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/screen/home/viewmodel/home_viewmodel.dart';
import 'package:spensr/services/transaction_service.dart';

@RoutePage()
class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late TabController _tabController;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    // Fetch transactions when home view initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final transactionService = Provider.of<TransactionService>(context, listen: false);
      transactionService.fetchTransactions();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colors = AppColors.of(context);

    // return MultiProvider(
    //   providers: [
    //     ChangeNotifierProvider(create: (_) => HomeViewModel()),
    //   ],
     return Scaffold(
        backgroundColor: colors.backgroundColor,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Good Morning, Pabs!",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Have a great day!",
                      style: TextStyle(
                        fontSize: 16,
                        color: colors.disabledText,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: colors.containerBG,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    tabs: const [
                      Tab(text: "Daily"),
                      Tab(text: "Weekly"),
                      Tab(text: "Monthly"),
                    ],
                    labelColor: Colors.white,
                    unselectedLabelColor: colors.disabledText,
                    indicator: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    DailyView(),
                    WeeklyView(),
                    MonthlyView(),
                  ],
                ),
              ),
            ],
          ),
        ),
     );
    
  }
}