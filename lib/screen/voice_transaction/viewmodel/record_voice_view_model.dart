import 'dart:async';
import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:spensr/config/api_config.dart';
import 'package:spensr/core/services/voice_transaction/extraction/extraction_orchestrator.dart';
import 'package:spensr/core/services/voice_transaction/extraction/on_device_llm_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/extraction/rule_based_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';
import 'package:spensr/localization/localized_strings.dart';
import 'package:spensr/screen/category/view/add_new_categories.dart';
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

  bool _isDisposed = false;

  bool _isNepali = false;
  bool get isNepali => _isNepali;

  String _activeLocale = 'en-US';
  String get activeLocale => _activeLocale;

  void toggleLanguage() {
    _isNepali = !_isNepali;
    _activeLocale = _isNepali ? 'ne-NP' : 'en-IN';
    notifyListeners();
  }

  VoiceState _state = VoiceState.idle;
  VoiceState get state => _state;

  void changeState(VoiceState newState) {
    if (_isDisposed) return;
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

  bool get isModelLoaded => _orchestrator.isModelLoaded;
  bool get isDownloading => _orchestrator.isDownloading;
  double get downloadProgress => _orchestrator.downloadProgress;

  Future<void> initialize() async {
    await fetchCategories();
    await _speechService.initialize();
    final installed = await _orchestrator.checkModelInstalled();
    if (!installed && await _orchestrator.hasPartialDownload()) {
      downloadAiModel();
    }
    if (_isDisposed) return;
    notifyListeners();
  }

  Future<void> downloadAiModel() async {
    if (_isDisposed) return;
    notifyListeners();
    try {
      await _orchestrator.downloadModel(onProgress: (_) {
        if (!_isDisposed) notifyListeners();
      });
    } catch (e) {}
    if (!_isDisposed) notifyListeners();
  }

  List<Category> _categories = [];
  static final String _baseUrl = '${ApiConfig.baseUrl}/api';

  Future<void> fetchCategories() async {
    setBusy(true);
    try {
      final String? userEmail = await TokenService.getUserEmail();
      final cleanEmail = userEmail?.trim() ?? "";
      final response = await http.get(
        Uri.parse('$_baseUrl/categories?email=$cleanEmail'),
      );
      if (_isDisposed) return;
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _categories = data.map((item) => Category.fromJson(item)).toList();
        debugPrint('DEBUG: Found ${_categories.length} categories for $cleanEmail');
      }
    } catch (e) {
      debugPrint('Error: $e');
    } finally {
      if (!_isDisposed) {
        setBusy(false);
        notifyListeners();
      }
    }
  }

  Future<void> onMicPressed() async {
    if (_isDisposed) return;

    if (_state == VoiceState.listening) {
      await _manualStop();
      return;
    }

    if (!_speechService.isAvailable) {
      final available = await _speechService.initialize();
      if (_isDisposed) return;
      if (!available) {
        _state = VoiceState.error;
        _errorMessage = "Speech recognition not available";
        notifyListeners();
        return;
      }
    }

    await _startListening();
  }
Future<void> _manualStop() async {
  if (_isDisposed) return;
  _speechService.cancelSilenceTimer();
  final textToProcess = _partialText.isNotEmpty ? _partialText : _finalText;
  if (textToProcess.isNotEmpty) {
    _finalText = textToProcess;
    await _process();
  } else {
    await _speechService.stopListening();
  
    _state = VoiceState.error;
    _errorMessage = "Didn't catch that. Please try again.";
    notifyListeners();
  }
}

  Future<void> _startListening() async {
    if (_isDisposed) return;

    final localeId = _isNepali ? 'ne-NP' : 'en-IN';
    _activeLocale = localeId;

    _state = VoiceState.listening;
    _partialText = '';
    _finalText = '';
    notifyListeners();

    _speechService.startListening(
      localeId: localeId,
      onPartial: (text) {
        if (_isDisposed) return;
        _partialText = text;
        notifyListeners();
      },
      onFinal: (text) {
        if (_isDisposed) return;
        _finalText = text;
        _partialText = text;
        notifyListeners();
        _process();
      },
      onSilenceTimeout: () {
        if (_isDisposed) return;
        _state = VoiceState.idle;
        _partialText = '';
        notifyListeners();
      },
      onStopped: () {
        if (_isDisposed) return;
        if (_finalText.isEmpty && _partialText.isNotEmpty) {
          _finalText = _partialText;
          _process();
        } else if (_finalText.isEmpty && _partialText.isEmpty) {
          _state = VoiceState.idle;
          notifyListeners();
        }
      },
    );
  }

  Future<void> _process() async {
    if (_isDisposed) return;
    if (_state == VoiceState.processing) return;

    await _speechService.stopListening();

    if (_finalText.isEmpty) {
      _state = VoiceState.error;
      _errorMessage = "Didn't catch that. Please try again.";
      notifyListeners();
      return;
    }
  if (_categories.isEmpty) {
    await fetchCategories();
  }

    _state = VoiceState.processing;
    notifyListeners();

    try {
      _extraction = await _orchestrator.extract(
        _finalText,
        _categories,
        language: _activeLocale,
      );
      if (_isDisposed) return;
      _state = VoiceState.complete;
      notifyListeners();
    } catch (_) {
      if (_isDisposed) return;
      _state = VoiceState.error;
      _errorMessage = LocalizedStrings.somethingWentWrong;
      notifyListeners();
    }
  }

  void reset() {
    if (_isDisposed) return;
    _state = VoiceState.idle;
    _partialText = '';
    _finalText = '';
    _extraction = null;
    _errorMessage = null;
    notifyListeners();
  }

  void addNewCategories(BuildContext context, {bool Function()? isMounted}) async {
    if (isMounted != null && !isMounted()) return;
    if (!context.mounted) return;
    FocusScope.of(context).unfocus();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddNewCategories(),
    );
    if (!_isDisposed) await fetchCategories();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _speechService.dispose();
    _orchestrator.cancelDownload();
    super.dispose();
  }
}

class SpeechService {
  final SpeechToText _speech = SpeechToText();

  Timer? _silenceTimer;
  Timer? _pauseDetectTimer;
  String _lastPartial = '';
  bool _isProcessingFinal = false;
  void Function()? _onStoppedCallback;

  bool _isAvailable = false;
  bool get isAvailable => _isAvailable;
  bool get isListening => _speech.isListening;

  Future<bool> initialize() async {
    _isAvailable = await _speech.initialize(
      onError: (error) {},
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          _pauseDetectTimer?.cancel();
          if (!_isProcessingFinal && _lastPartial.isNotEmpty) {
            _isProcessingFinal = true;
            _onStoppedCallback?.call();
          }
        }
      },
    );
    return _isAvailable;
  }

  Future<List<LocaleName>> getAvailableLocales() async {
    return await _speech.locales();
  }

  void cancelSilenceTimer() {
    _silenceTimer?.cancel();
    _silenceTimer = null;
  }

  void startListening({
    required void Function(String text) onPartial,
    required void Function(String text) onFinal,
    required void Function() onSilenceTimeout,
    required void Function() onStopped,
    String? localeId,
  }) {
    if (!_isAvailable) return;

    _lastPartial = '';
    _isProcessingFinal = false;
    _onStoppedCallback = onStopped;

    _silenceTimer = Timer(const Duration(seconds: 10), () {
      if (_lastPartial.isEmpty) {
        _speech.stop();
        onSilenceTimeout();
      }
    });

    _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        final words = result.recognizedWords.trim();
        if (words.isEmpty) return;

        _silenceTimer?.cancel();
        _silenceTimer = null;

        if (result.finalResult) {
          if (_isProcessingFinal) return;
          _isProcessingFinal = true;
          _pauseDetectTimer?.cancel();
          _lastPartial = words;
          onFinal(words);
        } else {
          _lastPartial = words;
          onPartial(words);

          _pauseDetectTimer?.cancel();
          _pauseDetectTimer = Timer(const Duration(seconds: 4), () {
            if (!_isProcessingFinal && _lastPartial.isNotEmpty) {
              _isProcessingFinal = true;
              onFinal(_lastPartial);
            }
          });
        }
      },
      listenFor: const Duration(seconds: 120),
      pauseFor: const Duration(seconds: 8),
      localeId: localeId,
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.dictation,
        cancelOnError: false,
        partialResults: true,
      ),
    );
  }

  Future<void> stopListening() async {
    _silenceTimer?.cancel();
    _pauseDetectTimer?.cancel();
    _silenceTimer = null;
    _pauseDetectTimer = null;
    _isProcessingFinal = false;
    _lastPartial = '';
    _onStoppedCallback = null;
    await _speech.stop();
  }

  void dispose() {
    _silenceTimer?.cancel();
    _pauseDetectTimer?.cancel();
    _onStoppedCallback = null;
    _speech.cancel();
  }
}