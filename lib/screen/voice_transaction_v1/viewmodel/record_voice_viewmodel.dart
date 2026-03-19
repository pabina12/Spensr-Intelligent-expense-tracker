import 'package:speech_to_text/speech_to_text.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';
import 'package:stacked/stacked.dart';
import 'package:injectable/injectable.dart';

// Import your custom services and models
import 'package:spensr/core/logger/logger_service.dart';
import 'package:spensr/features/category/models/category.dart';
import 'package:spensr/core/services/voice_transaction/extraction/extraction_orchestrator.dart';
import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';

@injectable
class RecordVoiceViewModel extends BaseViewModel {
  final ExtractionOrchestrator _orchestrator;
  final SpeechToText _speechToText = SpeechToText();
  final Log _log = Log(RecordVoiceViewModel);

  // State variables
  bool _isListening = false;
  String _transcribedText = '';
  double _soundLevel = 0.0;
  bool _isExtracting = false;
  ExtractedTransaction? _extractedResult;

  // Getters
  bool get isListening => _isListening;
  String get transcribedText => _transcribedText;
  double get soundLevel => _soundLevel;
  bool get isExtracting => _isExtracting;
  ExtractedTransaction? get extractedResult => _extractedResult;

  // Constructor with dependency injection
  RecordVoiceViewModel(this._orchestrator) {
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      bool available = await _speechToText.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _handleSpeechEnd();
          }
        },
        onError: (error) => _log.e('Speech Error: $error'),
      );
      if (!available) {
        _log.w("Speech recognition not available or denied");
      }
    } catch (e) {
      _log.e("Failed to initialize speech: $e");
    }
  }

  void onMicTapped(List<Category> availableCategories) async {
      print('Stopping listening and starting extraction');
    if (_isListening) {
      await stopAndExtract(availableCategories);
    } else {
      _startNewListeningSession();
    }
  }

  void _startNewListeningSession() async {
    _transcribedText = "";
    _extractedResult = null;
    _isListening = true;
    notifyListeners();

    await _speechToText.listen(
      onResult: (result) {
        _transcribedText = result.recognizedWords;
        if (!disposed) notifyListeners();
      },
      onSoundLevelChange: (level) {
        _soundLevel = level;
        if (!disposed) notifyListeners();
      },
      pauseFor: const Duration(seconds: 3),
      listenFor: const Duration(seconds: 30),
      partialResults: true,
      cancelOnError: true,
      listenMode: ListenMode.confirmation,
    );
  }

  /// Stops listening and triggers the Extraction Orchestrator
  Future<void> stopAndExtract(List<Category> categories) async {
    if (_isListening) {
      await _speechToText.stop();
      _isListening = false;
    }

    if (_transcribedText.isNotEmpty) {
      _isExtracting = true;
      notifyListeners();

      try {
        // Pass the transcribed text to your Tiered Extraction system
        _extractedResult = await _orchestrator.extract(_transcribedText, categories);
        _log.d('Extracted Result: $_extractedResult');
      } catch (e) {
        _log.e('Extraction Error: $e');
      } finally {
        _isExtracting = false;
        notifyListeners();
      }
    }
  }

  void _handleSpeechEnd() {
    _isListening = false;
    _soundLevel = 0.0;
    if (!disposed) notifyListeners();
  }

  Future<void> stopAndClose() async {
    if (_isListening) {
      await _speechToText.stop();
    }
  }
}