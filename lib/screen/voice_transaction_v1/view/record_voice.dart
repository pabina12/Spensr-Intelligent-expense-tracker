import 'dart:math' as math;
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:spensr/core/logger/logger_service.dart';
import 'package:spensr/core/services/voice_transaction/extraction/extraction_orchestrator.dart';
import 'package:spensr/core/services/voice_transaction/extraction/on_device_llm_extraction_service.dart';
import 'package:stacked/stacked.dart';
import 'package:provider/provider.dart';
import 'package:spensr/common/ui/custom_keyboard_hide.dart';
import 'package:spensr/common/ui/custom_scaffold.dart';
import 'package:spensr/screen/text_transaction/view/add_transaction_view.dart';
import 'package:spensr/theme/app_theme_manager.dart';

import '../../../core/services/voice_transaction/extraction/rule_based_extraction_service.dart';

@RoutePage()
class VoiceScreen extends StatelessWidget {
  final VoidCallback? onAdded;
  const VoiceScreen({super.key, this.onAdded});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppThemeManager>().isDark;

    // Voice screen stays dark/immersive always — but lightens slightly in light mode
    final bgCenter = isDark ? const Color(0xFF0D1B3E) : const Color(0xFF1A2550);
    final bgOuter = isDark ? const Color(0xFF040914) : const Color(0xFF0D1230);
    final micGlow = isDark ? const Color(0xFF42A5F5) : const Color(0xFF64B5F6);

    return ViewModelBuilder<RecordVoiceViewModel>.reactive(
      viewModelBuilder: () => RecordVoiceViewModel(),
      builder: (context, model, child) {
        return CustomKeyboardHide(
          child: CustomScaffold(
            backgroundColor: Colors.transparent,
            body: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.5,
                  colors: [bgCenter, bgOuter],
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 20),

                    // ── Theme toggle pill ──────────────────────────────────────
                    Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: GestureDetector(
                          onTap: () =>
                              context.read<AppThemeManager>().toggleTheme(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isDark ? Icons.dark_mode : Icons.light_mode,
                                  color: Colors.white70,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isDark ? 'Dark' : 'Light',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    if (model.isListening) const _ListeningBadge(),
                    const Spacer(),

                    // ── Mic ────────────────────────────────────────────────────
                    GestureDetector(
                      onTap: model.onMicTapped,
                      child: _SpensrMic(
                        isListening: model.isListening,
                        volume: model.soundLevel,
                        micGlow: micGlow,
                      ),
                    ),

                    const SizedBox(height: 40),

                    // ── Transcribed text ───────────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Text(
                        model.transcribedText.isEmpty
                            ? 'Speak your transaction...'
                            : model.transcribedText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(
                            alpha: model.transcribedText.isEmpty ? 0.6 : 1.0,
                          ),
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const Spacer(),

                    // ── Keyboard button ────────────────────────────────────────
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
                                builder: (_) => const TransactionPage(),
                              ),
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

// ── ViewModel ─────────────────────────────────────────────────────────────────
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

  Future<void> stopAndClose() async => _speechToText.stop();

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
          onResult: (result) async {
            _transcribedText = result.recognizedWords;
            final _extractedResult =
                await ExtractionOrchestrator(
                      RuleBasedExtractionService(),
                      OnDeviceLlmExtractionService(),
                    )
                    .extract(
                      _transcribedText,
                      [],
                    ) // TODO: pass actual categories
                    .then((extracted) {
                      debugPrint('Extracted Result: $extracted');
                      notifyListeners();
                    });
            // _extractedResult = await injection<>().extract(_transcribedText, categories);
            Log(VoiceScreen).d('Extracted Result: $_extractedResult');
            notifyListeners();
          },
          listenMode: ListenMode.dictation,
          partialResults: true,
          onDevice: false,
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

// ── Mic Widget ────────────────────────────────────────────────────────────────
class _SpensrMic extends StatelessWidget {
  final bool isListening;
  final double volume;
  final Color micGlow;

  const _SpensrMic({
    required this.isListening,
    required this.volume,
    required this.micGlow,
  });

  @override
  Widget build(BuildContext context) {
    double sensitivity = isListening
        ? (volume.abs() * 3.0).clamp(0.0, 50.0)
        : 0.0;

    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            // Outer glow ring
            AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              width: 140 + sensitivity,
              height: 140 + sensitivity,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: micGlow.withValues(alpha: isListening ? 0.2 : 0.0),
              ),
            ),
            // Mic button
            Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFF64D2FF), Color(0xFF007AFF)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x66007AFF),
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ],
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

// ── Wave Painter ──────────────────────────────────────────────────────────────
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

      if (x == 0)
        path.moveTo(x, y);
      else
        path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SiriWavePainter old) =>
      old.amplitude != amplitude;
}

// ── Listening Badge ───────────────────────────────────────────────────────────
class _ListeningBadge extends StatelessWidget {
  const _ListeningBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, color: Colors.white, size: 16),
          SizedBox(width: 8),
          Text(
            "Spensr is listening",
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

// ── Circle Action Button ──────────────────────────────────────────────────────
class _CircleActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  const _CircleActionButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.1),
          border: Border.all(color: Colors.white24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33007AFF),
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}
