import 'package:injectable/injectable.dart';
import 'package:spensr/core/services/voice_transaction/extraction/language_detector.dart';
import 'package:spensr/core/services/voice_transaction/extraction/on_device_llm_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/extraction/rule_based_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';
import 'package:spensr/core/services/voice_transaction/extraction/amount_parser.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';

import '../../../logger/logger_service.dart';

@LazySingleton()
class ExtractionOrchestrator {
  final RuleBasedExtractionService _ruleBased;
  final OnDeviceLlmExtractionService _onDeviceLlm;
  final Log _log = Log(ExtractionOrchestrator);

  ExtractionOrchestrator(this._ruleBased, this._onDeviceLlm);

  static const _confidenceThreshold = 0.7;

  bool get isModelLoaded => _onDeviceLlm.isModelLoaded;
  bool get isDownloading => _onDeviceLlm.isDownloading;
  double get downloadProgress => _onDeviceLlm.downloadProgress;

  Future<bool> checkModelInstalled() => _onDeviceLlm.checkModelInstalled();
  Future<bool> hasPartialDownload() => _onDeviceLlm.hasPartialDownload();
  void cancelDownload() => _onDeviceLlm.cancelDownload();
  Future<void> downloadModel({void Function(double)? onProgress}) =>
      _onDeviceLlm.downloadModel(onProgress: onProgress);

  Future<ExtractedTransaction> extract(
    String text,
    List<Category> categories, {
    String language = 'en-US',
  }) async {
    final detected = LanguageDetector.detect(text);
    final effectiveLang = detected != language ? detected : language;

    final ruleResult = await _ruleBased.extract(text, categories, language: effectiveLang);

    if (ruleResult.confidence >= _confidenceThreshold && ruleResult.isComplete) {
      return _validate(ruleResult, text);
    }

    if (_onDeviceLlm.isModelLoaded) {
      try {
        _log.d('llm-start');
        final llmResult = await _onDeviceLlm.extract(text, categories, language: effectiveLang);
        _log.d('llm-result $llmResult');
        return _validate(_merge(ruleResult, llmResult), text);
      } catch (e) {
        _log.w('LLM failed, using rule result: $e');
      }
    }

    return _validate(ruleResult, text);
  }

  ExtractedTransaction _merge(ExtractedTransaction rule, ExtractedTransaction llm) {
    final bool? mergedIsIncome;
    if (rule.isIncome != null && llm.isIncome != null) {
      if (rule.isIncome == llm.isIncome) {
        mergedIsIncome = rule.isIncome;
      } else {
        _log.w('isIncome conflict rule=${rule.isIncome} llm=${llm.isIncome}, trusting LLM');
        mergedIsIncome = llm.isIncome;
      }
    } else {
      mergedIsIncome = llm.isIncome ?? rule.isIncome;
    }

    final mergedAmount = (rule.amount != null && rule.amount! > 0)
        ? rule.amount
        : llm.amount ?? 0.0;

    final mergedTitle = (llm.title?.isNotEmpty == true) ? llm.title : rule.title;
    final mergedCategory = llm.categoryTitle ?? rule.categoryTitle;

    final base = (llm.confidence * 0.6) + (rule.confidence * 0.4);
    final isIncomeBonus = () {
      if (rule.isIncome != null && llm.isIncome != null) {
        return rule.isIncome == llm.isIncome ? 0.10 : -0.15;
      }
      return 0.0;
    }();

    return ExtractedTransaction(
      title: mergedTitle,
      amount: mergedAmount,
      categoryTitle: mergedCategory,
      isIncome: mergedIsIncome,
      confidence: (base + isIncomeBonus).clamp(0.0, 1.0),
      source: ExtractionTier.onDeviceLlm,
    );
  }

  ExtractedTransaction _validate(ExtractedTransaction t, String originalText) {
    var amount = t.amount ?? 0.0;

    if (amount > 10000000) {
      amount = _quickAmountScan(originalText) ?? 0.0;
    }

    final confidence = (amount == 0.0 && RegExp(r'\d').hasMatch(originalText))
        ? t.confidence * 0.5
        : t.confidence;

    return ExtractedTransaction(
      title: t.title,
      amount: amount,
      categoryTitle: t.categoryTitle,
      isIncome: t.isIncome,
      confidence: confidence,
      source: t.source,
    );
  }

  static double? _quickAmountScan(String text) {
    final m = amountRegex.firstMatch(text);
    if (m == null) return null;
    final s = (m.group(1) ?? m.group(2) ?? '').replaceAll(',', '');
    final v = double.tryParse(s);
    return (v != null && v > 0) ? v : null;
  }
}