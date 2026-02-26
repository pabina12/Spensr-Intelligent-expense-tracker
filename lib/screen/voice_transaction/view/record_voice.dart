import 'dart:math' as math;
import 'package:auto_route/auto_route.dart';
// Added for debugPrint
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
        return CustomKeyboardHide(
          child: CustomScaffold(
            backgroundColor: Colors.transparent,
            body: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                color: Color(0xFF040914),
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.5,
                  colors: [Color(0xFF0D1B3E), Color(0xFF040914)],
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    if (model.isListening) _ListeningBadge(),
                    const Spacer(),
                    GestureDetector(
                      onTap: model.onMicTapped,
                      child: _SpensrMic(
                        isListening: model.isListening,
                        volume: model.soundLevel,
                      ),
                    ),
                    const SizedBox(height: 40),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Text(
                        model.transcribedText.isEmpty
                            ? 'Speak your transaction...'
                            : model.transcribedText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          // Fixed: Using .withValues instead of .withOpacity
                          color: Colors.white.withValues(
                              alpha: model.transcribedText.isEmpty ? 0.6 : 1.0),
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 50),
                      child: _CircleActionButton(
                        icon: Icons.keyboard_alt_outlined,
                        onPressed: () async {
                          await model.stopAndClose();
                          if (context.mounted) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const TransactionPage()),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class RecordVoiceViewModel extends BaseViewModel {
  final SpeechToText _speechToText = SpeechToText();
  bool _isListening = false;
  String _transcribedText = '';
  double _soundLevel = 0.0;

  bool get isListening => _isListening;
  String get transcribedText => _transcribedText;
  double get soundLevel => _soundLevel;

  RecordVoiceViewModel() {
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    await _speechToText.initialize(
      // Fixed: Replaced print with debugPrint
      onError: (val) => debugPrint('Speech Error: $val'),
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          _isListening = false;
          _soundLevel = 0.0;
          notifyListeners();
        }
      },
    );
  }

  Future<void> stopAndClose() async {
    await _speechToText.stop();
  }

  void onMicTapped() async {
    if (_isListening) {
      await _speechToText.stop();
      _isListening = false;
      notifyListeners();
    } else {
      bool available = await _speechToText.initialize(
        onStatus: (status) => debugPrint('Status: $status'),
        onError: (error) => debugPrint('Error: $error'),
      );

      if (available) {
        _transcribedText = "";
        _isListening = true;
        notifyListeners();

        await _speechToText.listen(
          onResult: (result) {
            // High accuracy handling
            _transcribedText = result.recognizedWords;
            notifyListeners();
          },
          listenMode: ListenMode.dictation,
          partialResults: true,
          onDevice: false, // Required for better Nepali support via Cloud
          localeId: "ne_NP", 
          onSoundLevelChange: (level) {
            _soundLevel = level;
            notifyListeners();
          },
        );
      }
    }
  
  }
}

class _SpensrMic extends StatelessWidget {
  final bool isListening;
  final double volume;
  const _SpensrMic({required this.isListening, required this.volume});

  @override
  Widget build(BuildContext context) {
    double sensitivity = isListening ? (volume.abs() * 3.0).clamp(0.0, 50.0) : 0.0;

    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              width: 140 + sensitivity,
              height: 140 + sensitivity,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF42A5F5).withValues(alpha: isListening ? 0.2 : 0.0),
              ),
            ),
            Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFF64D2FF), Color(0xFF007AFF)],
                ),
              ),
              child: Icon(
                isListening ? Icons.mic : Icons.mic_none,
                size: 45,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 50),
        if (isListening)
          SizedBox(
            height: 50,
            width: 280,
            child: CustomPaint(
              painter: _SiriWavePainter(amplitude: sensitivity),
            ),
          ),
      ],
    );
  }
}

class _SiriWavePainter extends CustomPainter {
  final double amplitude;
  _SiriWavePainter({required this.amplitude});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final path = Path();
    final midY = size.height / 2;

    for (double x = 0; x <= size.width; x++) {
      double normalizedX = x / size.width;
      double tapering = math.sin(normalizedX * math.pi);
      double y = midY + math.sin(x * 0.1) * (amplitude + 5) * tapering;

      if (x == 0) path.moveTo(x, y);
      else path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SiriWavePainter oldDelegate) =>
      oldDelegate.amplitude != amplitude;
}

class _ListeningBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, color: Colors.white, size: 16),
          SizedBox(width: 8),
          Text("Spensr is listening",
              style: TextStyle(color: Colors.white, fontSize: 14)),
        ],
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  const _CircleActionButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.1),
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}