// lib/core/services/voice_transaction/extraction/extraction_orchestrator.dart
import 'package:injectable/injectable.dart';

// Resolved imports based on your file structure
import 'package:spensr/core/logger/logger_service.dart'; 
import 'package:spensr/features/category/models/category.dart'; 

import 'package:spensr/core/services/voice_transaction/extraction/on_device_llm_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/extraction/rule_based_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';

@LazySingleton()
class ExtractionOrchestrator {
  final RuleBasedExtractionService _ruleBased;
  final OnDeviceLlmExtractionService _onDeviceLlm;
  
  // Using the Log class as defined in your project
  final Log _log = Log(ExtractionOrchestrator);

  ExtractionOrchestrator(this._ruleBased, this._onDeviceLlm);

  static const _confidenceThreshold = 0.7;

  bool get isModelLoaded => _onDeviceLlm.isModelLoaded;
  bool get isDownloading => _onDeviceLlm.isDownloading;
  double get downloadProgress => _onDeviceLlm.downloadProgress;

  Future<bool> checkModelInstalled() => _onDeviceLlm.checkModelInstalled();

  Future<void> downloadModel({void Function(double)? onProgress}) =>
      _onDeviceLlm.downloadModel(onProgress: onProgress);

  Future<ExtractedTransaction> extract(
    String text,
    List<Category> categories,
  ) async {
    final ruleResult = await _ruleBased.extract(text, categories);
    
    if (ruleResult.confidence >= _confidenceThreshold &&
        ruleResult.isComplete) {
      return ruleResult;
    }

    if (_onDeviceLlm.isModelLoaded) {
      try {
        _log.d('llm-start');
        final llmResult = await _onDeviceLlm.extract(text, categories);
        _log.d('llm-result $llmResult');
        if (llmResult.isComplete) return llmResult;
      } catch (e) {
        _log.e('LLM extraction failed: $e');
      }
    }

    return ruleResult;
  }
}