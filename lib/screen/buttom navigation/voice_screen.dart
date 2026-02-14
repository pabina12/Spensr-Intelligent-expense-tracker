// import 'package:auto_route/auto_route.dart';
// import 'package:flutter/material.dart';
// import 'package:spensr/common/ui/custom_keyboard_hide.dart';
// import 'package:spensr/common/ui/custom_scaffold.dart';
// import 'package:spensr/screen/text_transaction/view/add_transaction_view.dart'; // Import TransactionPage
// import 'package:stacked/stacked.dart';

// @RoutePage()
// class VoiceScreen extends StatelessWidget {
//   final VoidCallback? onAdded;

//   const VoiceScreen({super.key, this.onAdded});

//   @override
//   Widget build(BuildContext context) {
//     return ViewModelBuilder<RecordVoiceViewModel>.reactive(
//       viewModelBuilder: () => RecordVoiceViewModel(),
//       builder: (context, model, child) {
//         return CustomKeyboardHide(
//           child: CustomScaffold(
//             floating: true,
//             onFabPressed: () async {
//               await model.onFabPressed();
//               // Trigger the callback or navigate to the TransactionPage when the + button is pressed
//               onAdded?.call();

//               // Use Navigator to push to TransactionPage directly
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (_) => TransactionPage()), // Directly push to the TransactionPage
//               );
//             },
//             body: Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   /// 🎤 Spensr Mic Animation
//                   _SpensrMic(isListening: model.isBusy),

//                   const SizedBox(height: 28),

//                   /// Status text
//                   Text(
//                     model.isBusy
//                         ? 'Listening...'
//                         : 'Tap the mic and speak',
//                     style: const TextStyle(
//                       color: Colors.white,
//                       fontSize: 18,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),

//                   const SizedBox(height: 8),

//                   /// Subtitle
//                   Text(
//                     'Say something like “Coffee 5 dollars”',
//                     style: TextStyle(
//                       color: Colors.white.withOpacity(0.6),
//                       fontSize: 14,
//                     ),
//                   ),

//                   const SizedBox(height: 20),

//                   /// Brand tagline
//                   const Text(
//                     "Just say it, we'll track it.",
//                     style: TextStyle(
//                       color: Colors.white60,
//                       fontSize: 13,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// class RecordVoiceViewModel extends BaseViewModel {
//   /// Whether mic is listening
//   bool _listening = false;

//   bool get isBusy => _listening;

//   /// Called when FAB is pressed
//   Future<void> onFabPressed() async {
//     _listening = !_listening;
//     notifyListeners();

//     if (_listening) {
//       // 🎙️ Start recording
//       await Future.delayed(const Duration(seconds: 2));
//     } else {
//       // 🧠 Stop recording & process
//     }
//   }
// }

// class _SpensrMic extends StatefulWidget {
//   final bool isListening;

//   const _SpensrMic({required this.isListening});

//   @override
//   State<_SpensrMic> createState() => _SpensrMicState();
// }

// class _SpensrMicState extends State<_SpensrMic>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _scale;

//   @override
//   void initState() {
//     super.initState();

//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1100),
//     );

//     _scale = Tween<double>(begin: 1.0, end: 1.18).animate(
//       CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
//     );

//     if (widget.isListening) {
//       _controller.repeat(reverse: true);
//     }
//   }

//   @override
//   void didUpdateWidget(covariant _SpensrMic oldWidget) {
//     super.didUpdateWidget(oldWidget);

//     if (widget.isListening) {
//       _controller.repeat(reverse: true);
//     } else {
//       _controller.stop();
//       _controller.reset();
//     }
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return ScaleTransition(
//       scale: _scale,
//       child: Stack(
//         alignment: Alignment.center,
//         children: [
//           /// Outer glow
//           Container(
//             width: 140,
//             height: 140,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: const Color(0xFF1EB6E7).withOpacity(0.15),
//             ),
//           ),

//           /// Inner glow
//           Container(
//             width: 100,
//             height: 100,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: const Color(0xFF1EB6E7).withOpacity(0.25),
//             ),
//           ),

//           /// Mic button
//           Container(
//             width: 72,
//             height: 72,
//             decoration: const BoxDecoration(
//               shape: BoxShape.circle,
//               color: Color(0xFF1EB6E7),
//             ),
//             child: const Icon(
//               Icons.mic,
//               size: 32,
//               color: Colors.white,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
