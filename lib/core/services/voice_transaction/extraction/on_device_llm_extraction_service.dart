import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:injectable/injectable.dart';

import 'package:spensr/core/logger/logger_service.dart';
import 'package:spensr/features/category/models/category.dart';
import 'package:spensr/core/services/voice_transaction/extraction/transaction_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';

@LazySingleton()
class OnDeviceLlmExtractionService implements TransactionExtractionService {
  // Matches the Log class implementation found in your project
  final Log _log = Log(OnDeviceLlmExtractionService);

  @override
  ExtractionTier get tier => ExtractionTier.onDeviceLlm;

  bool _isModelLoaded = false;
  bool get isModelLoaded => _isModelLoaded;

  bool _isDownloading = false;
  bool get isDownloading => _isDownloading;

  double _downloadProgress = 0.0;
  double get downloadProgress => _downloadProgress;

  static const _modelFileName = 'functiongemma-270M-it.task';
  static const _modelUrl =
      'https://huggingface.co/sasha-denisov/function-gemma-270M-it/resolve/main/functiongemma-270M-it.task';

  Future<bool> checkModelInstalled() async {
    _isModelLoaded = await FlutterGemma.isModelInstalled(_modelFileName);
    if (_isModelLoaded) {
      await FlutterGemma.installModel(modelType: ModelType.functionGemma)
          .fromNetwork(_modelUrl)
          .install();
    }
    return _isModelLoaded;
  }

  Future<void> downloadModel({void Function(double)? onProgress}) async {
    _isDownloading = true;
    _downloadProgress = 0.0;

    try {
      await FlutterGemma.installModel(modelType: ModelType.functionGemma)
          .fromNetwork(_modelUrl)
          .withProgress((progress) {
            _downloadProgress = progress / 100.0;
            onProgress?.call(_downloadProgress);
          })
          .install();

      _isModelLoaded = true;
    } finally {
      _isDownloading = false;
    }
  }

  @override
  Future<ExtractedTransaction> extract(
    String text,
    List<Category> categories,
  ) async {
    if (!_isModelLoaded) {
      throw StateError('On-device model not loaded');
    }

    final categoryNames = categories
        .where((c) => c.title != null)
        .map((c) => c.title!)
        .toList();

    final tools = [
      Tool(
        name: 'record_transaction',
        description:
            'ALWAYS call this to record the financial transaction the user describes. '
            'Extract the title, amount, category, and whether it is income or expense.',
        parameters: {
          'type': 'object',
          'properties': {
            'title': {
              'type': 'string',
              'description': 'Short transaction description',
            },
            'amount': {
              'type': 'number',
              'description': 'Transaction amount',
            },
            'category': {
              'type': 'string',
              'description': 'Transaction category, pick the closest match',
              'enum': categoryNames,
            },
            'isIncome': {
              'type': 'boolean',
              'description': 'true if income/earning, false if expense/spending',
            },
          },
          'required': ['title', 'amount', 'category', 'isIncome'],
        },
      ),
    ];

    final model = await FlutterGemma.getActiveModel(maxTokens: 512);
    final chat = await model.createChat(
      tools: tools,
      supportsFunctionCalls: true,
      modelType: ModelType.functionGemma,
      temperature: 0.1, // Lower temperature for more consistent JSON output
    );

    // Contextualized prompt to help the small model understand its role within Spensr
    await chat.addQueryChunk(Message.text(
      text: 'You are a financial assistant for Spensr. '
            'Categories: ${categoryNames.join(", ")}. '
            'Record this transaction: $text',
      isUser: true,
    ));

    ExtractedTransaction? result;
    final textBuffer = StringBuffer();

    await for (final response in chat.generateChatResponseAsync()) {
      if (response is FunctionCallResponse) {
        _log.d('function call: ${response.name} ${response.args}');
        result = _extractionFromArgs(response.args);
      } else if (response is TextResponse) {
        textBuffer.write(response.token);
      }
    }

    // Fallback parser if the library fails to catch the function call tokens
    if (result == null && textBuffer.isNotEmpty) {
      final rawText = textBuffer.toString();
      _log.w('model returned text, attempting fallback parse: $rawText');
      result = _tryParseFunctionGemmaText(rawText);
    }

    await model.close();

    return result ??
        const ExtractedTransaction(
          confidence: 0.0,
          source: ExtractionTier.onDeviceLlm,
        );
  }

  ExtractedTransaction _extractionFromArgs(Map<String, dynamic> args) {
    return ExtractedTransaction(
      title: args['title']?.toString(),
      amount: _toDouble(args['amount']),
      categoryTitle: args['category']?.toString(),
      isIncome: _toBool(args['isIncome']),
      confidence: 0.9,
      source: ExtractionTier.onDeviceLlm,
    );
  }

  ExtractedTransaction? _tryParseFunctionGemmaText(String text) {
    final regex = RegExp(
      r'<start_function_call>call:\w+\{(.+?)(?:\}<end_function_call>|\}|$)',
      dotAll: true,
    );
    final match = regex.firstMatch(text);
    if (match == null) return null;

    final paramsStr = match.group(1)!;
    final args = _parseFunctionGemmaParams(paramsStr);
    if (args.isEmpty) return null;

    return ExtractedTransaction(
      title: args['title']?.toString(),
      amount: _toDouble(args['amount']),
      categoryTitle: args['category']?.toString(),
      isIncome: _toBool(args['isIncome']),
      confidence: 0.85,
      source: ExtractionTier.onDeviceLlm,
    );
  }

  static Map<String, String> _parseFunctionGemmaParams(String paramsStr) {
    final params = <String, String>{};
    final regex = RegExp(r'(\w+):(?:<escape>(.*?)<escape>|([^,}<]+))');
    for (final m in regex.allMatches(paramsStr)) {
      final key = m.group(1)!;
      final value = (m.group(2) ?? m.group(3))?.trim();
      if (value != null && value.isNotEmpty) {
        params[key] = value;
      }
    }
    return params;
  }

  // Improved to handle common currency formatting (commas, etc.)
  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final cleanValue = v.toString().replaceAll(RegExp(r'[^\d.]'), '');
    return double.tryParse(cleanValue);
  }

  static bool? _toBool(dynamic v) {
    if (v == null) return null;
    if (v is bool) return v;
    final s = v.toString().toLowerCase();
    if (s == 'true' || s == '1' || s == 'yes') return true;
    if (s == 'false' || s == '0' || s == 'no') return false;
    return null;
  }
}