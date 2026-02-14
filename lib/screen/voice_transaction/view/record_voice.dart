import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:stacked/stacked.dart';

// Internal Project Imports
import 'package:spensr/common/ui/custom_keyboard_hide.dart';
import 'package:spensr/common/ui/custom_scaffold.dart';
import 'package:spensr/screen/text_transaction/view/add_transaction_view.dart';

@RoutePage()
class VoiceScreen extends StatelessWidget {
  final VoidCallback? onAdded;

  const VoiceScreen({super.key, this.onAdded});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<RecordVoiceViewModel>.reactive(
      viewModelBuilder: () => RecordVoiceViewModel(),
      builder: (context, model, child) {
        // We wrap the result in a Widget cast to ensure the builder is satisfied
        final Widget screenContent = CustomScaffold(
          floating: true,
          // The Plus Button to go to Add Transaction
          onFabPressed: () {
            onAdded?.call();
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TransactionPage()),
            );
          },
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0D1B3E), Color(0xFF040914)],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  
                  /// Spendsr Logo/Text
                  const Text(
                    'Spendsr',
                    style: TextStyle(
                      fontFamily: 'Pacifico',
                      color: Colors.white,
                      fontSize: 32,
                      fontStyle: FontStyle.italic,
                    ),
                  ),

                  const Spacer(),

                  /// 🎤 Animated Mic
                  GestureDetector(
                    onTap: model.onMicTapped,
                    child: _SpensrMic(isListening: model.isListening),
                  ),

                  const SizedBox(height: 60),

                  /// Live Transcription Text
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      model.transcribedText.isEmpty
                          ? 'Speak your transaction...'
                          : model.transcribedText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const Spacer(),

                  /// Close Button
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white54),
                      ),
                      child: const Icon(Icons.close, color: Colors.white, size: 28),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        );

        return CustomKeyboardHide(child: screenContent);
      },
    );
  }
}

// --- Unified ViewModel ---

class RecordVoiceViewModel extends BaseViewModel {
  final SpeechToText _speechToText = SpeechToText();
  bool _isListening = false;
  String _transcribedText = '';
  bool _available = false;

  bool get isListening => _isListening;
  String get transcribedText => _transcribedText;

  RecordVoiceViewModel() {
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    _available = await _speechToText.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          _isListening = false;
          notifyListeners();
        }
      },
    );
    notifyListeners();
  }

  void onMicTapped() async {
    if (_isListening) {
      await _speechToText.stop();
      _isListening = false;
    } else {
      _transcribedText = "";
      _isListening = true;
      notifyListeners();

      await _speechToText.listen(
        onResult: (result) {
          _transcribedText = result.recognizedWords;
          if (result.finalResult) _isListening = false;
          notifyListeners();
        },
      );
    }
    notifyListeners();
  }
}

// --- Pulse Animation Widget ---
// --- Pulse Animation Widget ---
class _SpensrMic extends StatefulWidget {
  final bool isListening;
  final double volume;

  const _SpensrMic({required this.isListening, this.volume = 0.0});

  @override
  State<_SpensrMic> createState() => _SpensrMicState();
}

class _SpensrMicState extends State<_SpensrMic> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _scale = Tween<double>(begin: 1.0, end: 1.25).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    if (widget.isListening) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _SpensrMic oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isListening && !oldWidget.isListening) {
      _controller.repeat(reverse: true);
    } else if (!widget.isListening) {
      _controller.reverse(); 
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // This adds the "ChatGPT" voice reaction effect
    double sensitivity = widget.isListening ? (widget.volume * 2.0).clamp(0.0, 40.0) : 0.0;

    return ScaleTransition(
      scale: _scale,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Reactive Outer Glow
          AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            width: 160 + sensitivity,
            height: 160 + sensitivity,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1EB6E7).withOpacity(widget.isListening ? 0.4 : 0.1),
                  blurRadius: 30 + sensitivity,
                  spreadRadius: 5 + (sensitivity / 2),
                )
              ],
              color: const Color(0xFF1EB6E7).withOpacity(0.1),
            ),
          ),
          // Main Mic Button
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.isListening ? const Color(0xFF1EB6E7) : Colors.transparent,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Icon(
              widget.isListening ? Icons.graphic_eq : Icons.mic, 
              size: 40, 
              color: Colors.white
            ),
          ),
        ],
      ),
    );
  }
}