import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:spensr/screen/profile/viewmodel/notification_viewmodel.dart';
import 'package:spensr/theme/app_theme_manager.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    // Mark all as read when screen opens
    Future.microtask(
      () => context.read<NotificationViewModel>().markAllRead(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm     = context.watch<NotificationViewModel>();
    final isDark = context.watch<AppThemeManager>().isDark;

    final bgColor   = isDark ? const Color(0xFF071126) : const Color(0xFFF0F4FF);
    final cardColor = isDark ? const Color(0xFF0A1633) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : Colors.black,
        actions: [
          if (vm.unreadCount > 0)
            TextButton(
              onPressed: vm.markAllRead,
              child: const Text(
                'Mark all read',
                style: TextStyle(color: Color(0xFF6366F1), fontSize: 12),
              ),
            ),
        ],
      ),
      body: vm.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.blueAccent),
            )
          : vm.items.isEmpty
              ? _buildEmpty(isDark)
              : RefreshIndicator(
                  color: const Color(0xFF6366F1),
                  onRefresh: () async {
                    // Stream auto-updates but pull-to-refresh feels natural
                    await Future.delayed(const Duration(milliseconds: 500));
                  },
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (vm.todayItems.isNotEmpty) ...[
                        _sectionLabel('Today', vm.todayItems.length, isDark),
                        ...vm.todayItems.map(
                          (n) => _tile(context, n, cardColor, isDark),
                        ),
                      ],
                      if (vm.earlierItems.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _sectionLabel('Earlier', vm.earlierItems.length, isDark),
                        ...vm.earlierItems.map(
                          (n) => _tile(context, n, cardColor, isDark),
                        ),
                      ],
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
    );
  }

  // ── Empty state ─────────────────────────────────────────────────────────────
  Widget _buildEmpty(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 72,
            color: isDark ? Colors.white12 : Colors.black12,
          ),
          const SizedBox(height: 16),
          Text(
            'No notifications yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white38 : Colors.black38,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Transactions and plan updates\nwill appear here',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white24 : Colors.black26,
            ),
          ),
        ],
      ),
    );
  }

  // ── Section label ───────────────────────────────────────────────────────────
  Widget _sectionLabel(String text, int count, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            text,
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: const TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  // ── Notification tile ───────────────────────────────────────────────────────
  Widget _tile(
    BuildContext context,
    NotificationItem n,
    Color cardColor,
    bool isDark,
  ) {
    final (icon, color) = switch (n.type) {
      'transaction' => (Icons.receipt_long_rounded,          Colors.blue),
      'payment'     => (Icons.account_balance_wallet_rounded, Colors.green),
      'system'      => (Icons.campaign_rounded,              Colors.purple),
      _             => (Icons.notifications_rounded,         Colors.grey),
    };

    return Dismissible(
      key: Key(n.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) =>
          context.read<NotificationViewModel>().deleteNotification(n.id),
      child: GestureDetector(
        onTap: () => context.read<NotificationViewModel>().markRead(n.id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
            border: n.isRead
                ? null
                : Border.all(
                    color: const Color(0xFF6366F1).withOpacity(0.4),
                    width: 1.5,
                  ),
            boxShadow: isDark
                ? []
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Icon ───────────────────────────────────────────────────────
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 14),

              // ── Title + body ────────────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      n.body,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white60 : Colors.black54,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // ── Time + unread dot ───────────────────────────────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    timeago.format(n.createdAt),
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                  if (!n.isRead) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF6366F1),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}