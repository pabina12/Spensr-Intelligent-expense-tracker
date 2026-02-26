import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/services/token_service.dart';

import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/screen/authentication/view/login_page.dart';
import 'package:spensr/screen/subscription/view/premium_page.dart';
import 'package:spensr/services/transaction_service.dart';

class AccountView extends StatefulWidget {
  const AccountView({super.key});

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<ProfileViewModel>().loadUserData());
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    const themeColor = Color(0xFF071126);

    return Scaffold(
      backgroundColor: themeColor,
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
          : SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 60),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A1633),
                      borderRadius: BorderRadius.circular(35),
                    ),
                    child: Column(
                      children: [
                        _buildProfileHeader(vm),
                        const SizedBox(height: 25),
                        _buildUpgradeCard(context, vm),
                        const SizedBox(height: 25),
                        _buildMenuSection(context, vm),
                        const SizedBox(height: 30),
                        _buildLogoutButton(context, vm),
                      ],
                    ),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileHeader(ProfileViewModel vm) {
    // ✅ Plan badge colour based on plan key
    final Color planColor = switch (vm.planKey) {
      'trial'     => Colors.blue,
      'elite'     => Colors.purple,
      'royal'     => Colors.orange,
      'unlimited' => Colors.green,
      _           => Colors.grey, // 'none'
    };

    return Column(
      children: [
        CircleAvatar(
          radius: 55,
          backgroundImage: NetworkImage(vm.profileImage),
          backgroundColor: Colors.white10,
        ),
        const SizedBox(height: 15),
        Text(
          'Hey, ${vm.name}!',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),

        // ── Plan badge + countdown row ────────────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Plan Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: planColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: planColor.withOpacity(0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    vm.planKey == 'none'
                        ? Icons.lock_outline
                        : Icons.workspace_premium,
                    color: planColor,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    vm.planName, // "No Plan" | "7-Day Trial" | "Elite" | "Royal" | "Unlimited"
                    style: TextStyle(
                      color: planColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // ✅ Countdown badge — only for finite plans (not 'none' or 'unlimited')
            if (vm.timeLeft.isNotEmpty && vm.planKey != 'unlimited') ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: vm.timeLeft == 'Expired'
                      ? Colors.red.withOpacity(0.15)
                      : Colors.redAccent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: vm.timeLeft == 'Expired'
                        ? Colors.red.withOpacity(0.6)
                        : Colors.redAccent.withOpacity(0.5),
                  ),
                ),
                child: Text(
                  vm.timeLeft,
                  style: TextStyle(
                    color: vm.timeLeft == 'Expired' ? Colors.red : Colors.redAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],

            // ✅ Unlimited — show ∞ badge instead of countdown
            if (vm.planKey == 'unlimited') ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.green.withOpacity(0.5)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.all_inclusive, color: Colors.green, size: 13),
                    SizedBox(width: 4),
                    Text(
                      'Never expires',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildUpgradeCard(BuildContext context, ProfileViewModel vm) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PremiumPage(userEmail: vm.email)),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              height: 50,
              width: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF00D2FF), Color(0xFF3A7BD5)],
                ),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ✅ Change label based on whether user has a plan
                  Text(
                    vm.planKey == 'none' ? "Upgrade Your Plan" : "Manage Your Plan",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    vm.planKey == 'none'
                        ? "Unlock premium features"
                        : "View or change your subscription",
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuSection(BuildContext context, ProfileViewModel vm) {
    return Column(
      children: [
        _menuItem(Icons.person_outline, "Personal Details", Colors.blueAccent, () {}),
        _menuItem(Icons.security, "Security", Colors.cyanAccent, () {}),
        _menuItem(Icons.workspace_premium_outlined, "Choose a Plan", Colors.blue, () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => PremiumPage(userEmail: vm.email)),
          );
        }),
        _menuItem(Icons.notifications_none, "Notification", Colors.lightBlue, () {}),
        _menuItem(Icons.palette_outlined, "Theme", Colors.cyan, () {}),
      ],
    );
  }

  Widget _menuItem(IconData icon, String title, Color iconColor, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: iconColor),
      title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16)),
      trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 14),
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildLogoutButton(BuildContext context, ProfileViewModel vm) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1B2544),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        onPressed: () => _confirmLogout(context, vm),
        child: const Text(
          "Logout",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, ProfileViewModel vm) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A1633),
        title: const Text("Logout", style: TextStyle(color: Colors.white)),
        content: const Text(
          "Confirm logout from Spensr?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              await TokenService.clear();

              context.read<ProfileViewModel>().clearProfile();
              context.read<TransactionService>().clearData();
              context.read<GetTransactionViewModel>().clearTransactions();

              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                  (r) => false,
                );
              }
            },
            child: const Text("Logout", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}