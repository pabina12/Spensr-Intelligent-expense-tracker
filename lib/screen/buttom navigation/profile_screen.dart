// import 'package:flutter/material.dart';
// import 'package:spensr/screen/authentication/view/login_page.dart';

// class ProfileScreen extends StatelessWidget {
//   const ProfileScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Container(
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//             colors: [
//               Color(0xFF0B1C44),
//               Color(0xFF07132E),
//             ],
//           ),
//         ),
//         child: SafeArea(
//           child: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 IconButton(
//                   onPressed: () => Navigator.pop(context),
//                   icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
//                 ),
//                 const SizedBox(height: 12),
//                 Center(
//                   child: Column(
//                     children: [
//                       const CircleAvatar(
//                         radius: 42,
//                         backgroundImage: NetworkImage(
//                           'https://i.pravatar.cc/150',
//                         ),
//                       ),
//                       const SizedBox(height: 12),
//                       const Text(
//                         'Hey, Whiterabbit2938!',
//                         style: TextStyle(
//                           color: Colors.white,
//                           fontSize: 18,
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                       const SizedBox(height: 6),
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 10,
//                           vertical: 4,
//                         ),
//                         decoration: BoxDecoration(
//                           color: Colors.orange.withOpacity(0.15),
//                           borderRadius: BorderRadius.circular(20),
//                         ),
//                         child: const Text(
//                           '👑 Standard',
//                           style: TextStyle(
//                             color: Colors.orange,
//                             fontSize: 12,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 24),
//                 const _UpgradeCard(),
//                 const SizedBox(height: 20),
//                 _SettingsCard(),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

// class _UpgradeCard extends StatelessWidget {
//   const _UpgradeCard();

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: Colors.white.withOpacity(0.08),
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(10),
//             decoration: BoxDecoration(
//               color: Colors.blueAccent,
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: const Icon(Icons.auto_awesome, color: Colors.white),
//           ),
//           const SizedBox(width: 12),
//           const Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'Upgrade Your Plan',
//                   style: TextStyle(
//                     color: Colors.white,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//                 SizedBox(height: 4),
//                 Text(
//                   'And get more features',
//                   style: TextStyle(
//                     color: Colors.white70,
//                     fontSize: 12,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           const Icon(
//             Icons.arrow_forward_ios,
//             color: Colors.white70,
//             size: 16,
//           ),
//         ],
//       ),
//     );
//   }
// }

// class _SettingsCard extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(vertical: 8),
//       decoration: BoxDecoration(
//         color: Colors.white.withOpacity(0.08),
//         borderRadius: BorderRadius.circular(20),
//       ),
//       child: Column(
//         children: [
//           _SettingTile(
//             icon: Icons.person,
//             title: 'Personal Details',
//             onTap: () {},
//           ),
//           _SettingTile(
//             icon: Icons.security,
//             title: 'Security',
//             onTap: () {},
//           ),
//           _SettingTile(
//             icon: Icons.workspace_premium,
//             title: 'Choose a Plan',
//             onTap: () {},
//           ),
//           _SettingTile(
//             icon: Icons.notifications,
//             title: 'Notification',
//             onTap: () {},
//           ),
//           _SettingTile(
//             icon: Icons.color_lens,
//             title: 'Theme',
//             onTap: () {},
//           ),
//           const Divider(color: Colors.white24),
//           _SettingTile(
//             icon: Icons.logout,
//             title: 'Logout',
//             isLogout: true,
//             onTap: () {
//               Navigator.of(context).pushAndRemoveUntil(
//                 MaterialPageRoute(builder: (_) => const LoginPage()),
//                 (route) => false,
//               );
//             },
//           ),
//         ],
//       ),
//     );
//   }
// }

// class _SettingTile extends StatelessWidget {
//   final IconData icon;
//   final String title;
//   final VoidCallback onTap;
//   final bool isLogout;

//   const _SettingTile({
//     required this.icon,
//     required this.title,
//     required this.onTap,
//     this.isLogout = false,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final color = isLogout ? Colors.redAccent : Colors.white;

//     return ListTile(
//       leading: Icon(icon, color: color),
//       title: Text(
//         title,
//         style: TextStyle(
//           color: color,
//           fontWeight: FontWeight.w500,
//         ),
//       ),
//       trailing: const Icon(
//         Icons.arrow_forward_ios,
//         size: 14,
//         color: Colors.white70,
//       ),
//       onTap: onTap,
//     );
//   }
// }
