import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:spensr/config/api_config.dart';
import 'package:spensr/core/services/voice_transaction/extraction/extraction_orchestrator.dart';
import 'package:spensr/core/services/voice_transaction/extraction/on_device_llm_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/extraction/rule_based_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';
// import 'package:spensr/features/category/models/category.dart';
import 'package:spensr/localization/localized_strings.dart';
import 'package:spensr/screen/category/view/add_new_categories.dart';
import 'package:spensr/screen/text_transaction/view/add_transaction_view.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';
import 'package:spensr/services/token_service.dart';
import 'package:stacked/stacked.dart';

import '../../../core/logger/logger_service.dart';

enum VoiceState { idle, listening, processing, error, complete }

class RecordVoiceViewModel extends BaseViewModel {
  final Log _log = Log(RecordVoiceViewModel);
  final SpeechService _speechService = SpeechService();

  final ExtractionOrchestrator _orchestrator = ExtractionOrchestrator(
    RuleBasedExtractionService(),
    OnDeviceLlmExtractionService(),
  );

  VoiceState _state = VoiceState.idle;
  VoiceState get state => _state;

  void changeState(VoiceState newState) {
    _state = newState;
    notifyListeners();
  }

  String _partialText = '';
  String get partialText => _partialText;

  String _finalText = '';
  String get finalText => _finalText;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  ExtractedTransaction? _extraction;
  ExtractedTransaction? get extraction => _extraction;

  // AI model state
  bool get isModelLoaded => _orchestrator.isModelLoaded;
  bool get isDownloading => _orchestrator.isDownloading;
  double get downloadProgress => _orchestrator.downloadProgress;

  Future<void> initialize() async {
    await fetchCategories();
    await _speechService.initialize();
    final installed = await _orchestrator.checkModelInstalled();
    if (!installed && await _orchestrator.hasPartialDownload()) {
      // Auto-resume interrupted download
      downloadAiModel();
    }
    notifyListeners();
  }

  Future<void> downloadAiModel() async {
    notifyListeners();
    try {
      await _orchestrator.downloadModel(onProgress: (_) => notifyListeners());
    } catch (e) {}
    notifyListeners();
  }

  List<Category> _categories = [];

  static final String _baseUrl = '${ApiConfig.baseUrl}/api';

  Future<void> fetchCategories() async {
    setBusy(true);
    try {
      final String? userEmail = await TokenService.getUserEmail();
      // Use .trim() to prevent hidden whitespace issues
      final cleanEmail = userEmail?.trim() ?? "";

      final response = await http.get(
        Uri.parse('$_baseUrl/categories?email=$cleanEmail'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _categories = data.map((item) => Category.fromJson(item)).toList();
        debugPrint(
          'DEBUG: Found ${_categories.length} categories for $cleanEmail',
        );
      }
    } catch (e) {
      debugPrint('Error: $e');
    } finally {
      setBusy(false);
      notifyListeners();
    }
  }

  Future<void> onMicPressed() async {
    if (_state == VoiceState.listening) {
      await _stopAndProcess();
      return;
    }

    _log.d(_speechService.isAvailable, tag: 'speech-service-available');

    if (!_speechService.isAvailable) {
      final available = await _speechService.initialize();
      if (!available) {
        _state = VoiceState.error;
        _errorMessage = "Speech recognition not available";
        notifyListeners();
        return;
      }
    }

    await _startListening();
  }

  Future<void> _startListening() async {
    _state = VoiceState.listening;
    _partialText = '';
    _finalText = '';
    notifyListeners();

    await _speechService.startListening(
      onResult: (text) {
        _finalText = text;
        _stopAndProcess();
      },
      onPartial: (text) {
        _partialText = text;
        notifyListeners();
      },
    );
  }

  Future<ExtractedTransaction?> _stopAndProcess() async {
    await _speechService.stopListening();

    if (_finalText.isEmpty) _finalText = _partialText;
    if (_finalText.isEmpty) {
      _state = VoiceState.error;
      _errorMessage = "Didn't catch that. Please try again.";
      notifyListeners();
      return null;
    }

    _state = VoiceState.processing;
    notifyListeners();

    try {
      _extraction = await _orchestrator.extract(_finalText, _categories);
      _state = VoiceState.complete;
      notifyListeners();
    } catch (_) {
      _state = VoiceState.error;
      _errorMessage = LocalizedStrings.somethingWentWrong;
    }

    notifyListeners();
    return _extraction;
  }

  void reset() {
    _state = VoiceState.idle;
    _partialText = '';
    _finalText = '';
    _extraction = null;
    _errorMessage = null;
    notifyListeners();
  }

  void addNewCategories(BuildContext context) async {
    FocusScope.of(context).unfocus();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddNewCategories(),
    );
    await fetchCategories();
  }

  @override
  void dispose() {
    _orchestrator.cancelDownload();
    super.dispose();
  }
}

class SpeechService {
  final SpeechToText _speech = SpeechToText();

  bool _isAvailable = false;
  bool get isAvailable => _isAvailable;
  bool get isListening => _speech.isListening;

  Future<bool> initialize() async {
    _isAvailable = await _speech.initialize(
      onError: (error) {},
      onStatus: (status) {},
    );
    return _isAvailable;
  }

  Future<void> startListening({
    required void Function(String finalResult) onResult,
    void Function(String partial)? onPartial,
    void Function()? onDone,
  }) async {
    if (!_isAvailable) return;

    await _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        if (result.finalResult) {
          onResult(result.recognizedWords);
        } else {
          onPartial?.call(result.recognizedWords);
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.dictation,
        cancelOnError: true,
      ),
    );
  }

  Future<void> stopListening() async {
    await _speech.stop();
  }

  void dispose() {
    _speech.cancel();
  }
}
