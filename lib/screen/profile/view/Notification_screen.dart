import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/theme/app_theme_manager.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppThemeManager>().isDark;
    final bgColor = isDark ? const Color(0xFF071126) : const Color(0xFFF0F4FF);
    final cardColor = isDark ? const Color(0xFF0A1633) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: const Text("Notifications", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : Colors.black,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildNotificationSection("Today", [
            _notificationTile(
              icon: Icons.account_balance_wallet,
              title: "Payment Successful",
              desc: "Your eSewa payment for Premium Plan was verified.",
              time: "2m ago",
              color: Colors.green,
              cardColor: cardColor,
              isDark: isDark,
            ),
            _notificationTile(
              icon: Icons.receipt_long,
              title: "Transaction Added",
              desc: "Parsed: 'Sent 500 to Ram' successfully.",
              time: "1h ago",
              color: Colors.blue,
              cardColor: cardColor,
              isDark: isDark,
            ),
          ]),
          const SizedBox(height: 20),
          _buildNotificationSection("Earlier", [
            _notificationTile(
              icon: Icons.warning_amber_rounded,
              title: "Budget Alert",
              desc: "You have reached 80% of your Food budget.",
              time: "Yesterday",
              color: Colors.orange,
              cardColor: cardColor,
              isDark: isDark,
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildNotificationSection(String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...items,
      ],
    );
  }

  Widget _notificationTile({
    required IconData icon,
    required String title,
    required String desc,
    required String time,
    required Color color,
    required Color cardColor,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.1),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                Text(desc, style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.black54)),
              ],
            ),
          ),
          Text(time, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }
}
