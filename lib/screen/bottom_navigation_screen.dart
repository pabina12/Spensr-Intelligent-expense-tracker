import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/screen/home/view/homeview.dart';
import 'package:spensr/screen/profile/view/profile_view.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/screen/report/view/report.dart';
import 'package:spensr/screen/text_transaction/view/add_transaction_view.dart';
import 'package:spensr/screen/voice_transaction/view/record_voice_view.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/common/utils/my_snackbar.dart';

@RoutePage()
class BottomNavigationScreen extends StatefulWidget {
  final bool showWelcome;
  const BottomNavigationScreen({super.key, this.showWelcome = false});

  @override
  State<BottomNavigationScreen> createState() => _BottomNavigationScreenState();
}

class _BottomNavigationScreenState extends State<BottomNavigationScreen> {
  int _currentIndex = 0;

  List<Widget> get _screens => [
        const HomeScreen(),
        const TransactionPage(),
        const RecordVoiceView(),
        const TransactionReportView(),
        const AccountView(),
      ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProfileViewModel>().loadUserData();
        if (widget.showWelcome) {
          SnackbarUtils.showSuccess(context, "Login successful! Welcome back 👋");
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.backgroundColor,
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomAppBar(
          color: const Color(0xFF1A2F4D),
          elevation: 0,
          shape: const CircularNotchedRectangle(),
          notchMargin: 8.0,
          child: SizedBox(
            height: 65,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(Icons.home_rounded, 'Home', 0, colors),
                _buildNavItem(Icons.receipt_long_rounded, 'Transactions', 1, colors),
                const SizedBox(width: 60),
                _buildNavItem(Icons.bar_chart_rounded, 'Reports', 3, colors),
                _buildNavItem(Icons.person_rounded, 'Profile', 4, colors),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFF4FC3F7), Color(0xFF29B6F6)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF29B6F6).withOpacity(0.4),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () => setState(() => _currentIndex = 2),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.mic_rounded, size: 32, color: Colors.white),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index, AppColors colors) {
    final isSelected = _currentIndex == index;
    final activeColor = colors.primary;
    final inactiveColor = colors.disabledText;

    return InkWell(
      onTap: () => setState(() => _currentIndex = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: isSelected ? activeColor : inactiveColor, size: 26),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? activeColor : inactiveColor,
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}