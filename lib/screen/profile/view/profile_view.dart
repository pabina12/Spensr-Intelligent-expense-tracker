import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Added
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/screen/authentication/view/login_page.dart';

class AccountView extends StatefulWidget {
  const AccountView({super.key});

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
  @override
  void initState() {
    super.initState();
    // Fetch MongoDB data on load
    Future.microtask(() => context.read<ProfileViewModel>().loadUserData());
  }

  @override
  Widget build(BuildContext context) {
    // Listen to the ViewModel
    final vm = context.watch<ProfileViewModel>();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B1C44), Color(0xFF07132E)],
          ),
        ),
        child: SafeArea(
          child: vm.isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                      ),
                      const SizedBox(height: 12),

                      /// Profile Section (Dynamic)
                      Center(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 42,
                              backgroundColor: Colors.white10,
                              backgroundImage: NetworkImage(vm.profileImage),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Hey, ${vm.name}!',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _buildStatusBadge(vm.isPremium),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),
                      _UpgradeCard(isPremium: vm.isPremium),
                      const SizedBox(height: 20),
                      _SettingsCard(vm: vm),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool isPremium) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (isPremium ? Colors.amber : Colors.orange).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isPremium ? '👑 Premium' : '⭐ Standard',
        style: TextStyle(
          color: isPremium ? Colors.amber : Colors.orange,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// --- HELPER WIDGETS (Moved outside the state class) ---

class _UpgradeCard extends StatelessWidget {
  final bool isPremium;
  const _UpgradeCard({required this.isPremium});

  @override
  Widget build(BuildContext context) {
    if (isPremium) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () {
        // TODO: Navigate to Payment Screen
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blueAccent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Upgrade Your Plan',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  SizedBox(height: 4),
                  Text('And get more features',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 16),
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final ProfileViewModel vm;
  const _SettingsCard({required this.vm});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          _SettingTile(icon: Icons.person, title: 'Personal Details', onTap: () {}),
          _SettingTile(icon: Icons.workspace_premium, title: 'Choose a Plan', onTap: () {}),
          const Divider(color: Colors.white24, indent: 20, endIndent: 20),
          _SettingTile(
            icon: Icons.logout,
            title: 'Logout',
            isLogout: true,
            onTap: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('auth_token');
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool isLogout;

  const _SettingTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.isLogout = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isLogout ? Colors.redAccent : Colors.white;

    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(
        title,
        style: TextStyle(color: color, fontWeight: FontWeight.w500),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white70),
      onTap: onTap,
    );
  }
}