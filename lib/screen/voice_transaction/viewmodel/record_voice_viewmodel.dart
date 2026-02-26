import 'package:speech_to_text/speech_to_text.dart';
import 'package:stacked/stacked.dart';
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
    // Make sure to handle the case where the user denies permission
    bool available = await _speechToText.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          _isListening = false;
          _soundLevel = 0.0;
          if (!disposed) notifyListeners();
        }
      },
      onError: (errorNotification) => print('Error: $errorNotification'),
    );
    if (!available) {
      print("The user has denied the use of speech recognition.");
    }
  }

  Future<void> stopAndClose() async {
    if (_isListening) {
      await _speechToText.stop();
      _isListening = false;
    }
  }

  void onMicTapped() async {
    if (_isListening) {
      await _speechToText.stop();
      _isListening = false;
      notifyListeners();
    } else {
      // Clear previous text when starting a new session
      _transcribedText = "";
      _isListening = true;
      notifyListeners();

      await _speechToText.listen(
        onResult: (result) {
          // result.recognizedWords contains the text
          _transcribedText = result.recognizedWords;
          // notifyListeners() updates the UI immediately
          if (!disposed) notifyListeners(); 
        },
        onSoundLevelChange: (level) {
          _soundLevel = level;
          if (!disposed) notifyListeners();
        },
        // IMPORTANT: These settings ensure real-time updates
        pauseFor: const Duration(seconds: 3),
        listenFor: const Duration(seconds: 30),
        partialResults: true, // This shows text WHILE you are speaking
        cancelOnError: true,
        listenMode: ListenMode.confirmation,
      );
    }
  }
}