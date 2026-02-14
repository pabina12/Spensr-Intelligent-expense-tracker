import 'package:speech_to_text/speech_to_text.dart';
import 'package:stacked/stacked.dart';
class RecordVoiceViewModel extends BaseViewModel {
  final SpeechToText _speechToText = SpeechToText();
  bool _isListening = false;
  String _transcribedText = '';
  double _soundLevel = 0.0; // To drive the glow intensity

  bool get isListening => _isListening;
  String get transcribedText => _transcribedText;
  double get soundLevel => _soundLevel;

  RecordVoiceViewModel() {
    _initSpeech();
  }
  
  bool? get isDisposed => null;

  Future<void> _initSpeech() async {
    await _speechToText.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          _isListening = false;
          _soundLevel = 0.0;
          if (!isDisposed!) notifyListeners(); // Safe check
        }
      },
    );
  }

  void onMicTapped() async {
    if (_isListening) {
      await _speechToText.stop();
      _isListening = false;
      _soundLevel = 0.0;
    } else {
      _transcribedText = "";
      _isListening = true;
      if (!isDisposed!) notifyListeners();

      await _speechToText.listen(
        onResult: (result) {
          _transcribedText = result.recognizedWords;
          if (result.finalResult) _isListening = false;
          if (!isDisposed!) notifyListeners();
        },
        // This provides the "ChatGPT" style reactive pulse
        onSoundLevelChange: (level) {
          _soundLevel = level;
          if (!isDisposed!) notifyListeners();
        },
      );
    }
  }
}