import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/dio.dart' as dio show CancelToken;
import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart' show getApplicationSupportDirectory;
import 'package:spensr/core/logger/logger_service.dart';
import 'package:spensr/core/services/voice_transaction/extraction/transaction_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';
import 'package:spensr/core/services/voice_transaction/extraction/amount_parser.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';
import 'package:string_similarity/string_similarity.dart';

@LazySingleton()
class OnDeviceLlmExtractionService implements TransactionExtractionService {
  final Log _log = Log(OnDeviceLlmExtractionService);

  @override
  ExtractionTier get tier => ExtractionTier.onDeviceLlm;

  bool _isModelLoaded = false;
  bool get isModelLoaded => _isModelLoaded;

  bool _isDownloading = false;
  bool get isDownloading => _isDownloading;

  double _downloadProgress = 0.0;
  double get downloadProgress => _downloadProgress;

  dio.CancelToken? _cancelToken;

  static const _modelFileName = 'gemma3-1b-it-int4.task';
  static const _tmpModelFileName = 'gemma3-1b-it-int4.task.tmp';
  static const _driveFileId = '1fK9K5ftGx4jN3y0OT0igHYUka6ed_HKB';
  static const _minModelSizeBytes = 1048576;

  static const _categoryKeywords = <String, List<String>>{
    'Food': [
      'restaurant', 'meal', 'lunch', 'dinner', 'breakfast', 'snack',
      'coffee', 'tea', 'drink', 'food', 'eat', 'ate', 'pizza', 'burger',
      'rice', 'bread', 'cake', 'noodle', 'momo', 'hotel', 'cafe', 'dhaba',
      'खाना', 'खाजा', 'भात', 'दाल', 'रोटी', 'भोजन', 'रेस्टुरेन्ट', 'ढाबा', 'चिया',
    ],
    'Transport': [
      'car', 'taxi', 'uber', 'bus', 'train', 'fuel', 'gas', 'petrol',
      'diesel', 'ride', 'flight', 'parking', 'fare', 'ticket', 'auto',
      'bike', 'scooter',
      'गाडी', 'बस', 'ट्याक्सी', 'भाडा', 'सवारी', 'माइक्रो', 'टेम्पो', 'रिक्सा',
    ],
    'Shopping': [
      'clothes', 'shoes', 'store', 'amazon', 'online', 'electronics',
      'shirt', 'pant', 'dress', 'bag', 'watch',
      'किनमेल', 'सपिङ', 'पसल', 'बजार', 'सामान', 'कपडा',
    ],
    'Groceries': [
      'grocery', 'groceries', 'supermarket', 'vegetables', 'fruits',
      'milk', 'bread', 'rice', 'dal', 'oil', 'spices', 'chicken', 'fish',
      'egg', 'potato', 'onion', 'tomato',
      'किराना', 'तरकारी', 'फलफूल', 'दूध', 'चामल', 'तेल', 'मसला',
    ],
    'Education': [
      'school', 'college', 'course', 'book', 'tuition', 'class',
      'study', 'fee', 'fees', 'exam',
      'स्कूल', 'कलेज', 'पढाई', 'किताब', 'ट्युसन', 'शिक्षा',
    ],
    'Health': [
      'hospital', 'medicine', 'doctor', 'clinic', 'pharmacy', 'health',
      'checkup', 'treatment', 'lab', 'test', 'dental',
      'अस्पताल', 'औषधी', 'डाक्टर', 'क्लिनिक', 'दवाई',
    ],
    'Utilities': [
      'electricity', 'water', 'internet', 'phone', 'mobile', 'recharge',
      'wifi', 'data', 'subscription', 'netflix', 'spotify', 'broadband',
      'बिजुली', 'पानी', 'इन्टरनेट', 'फोन', 'मोबाइल', 'रिचार्ज',
    ],
    'Entertainment': [
      'entertainment', 'cinema', 'movie', 'game', 'party', 'travel',
      'trip', 'tour', 'concert', 'show', 'gym', 'fitness',
      'मनोरञ्जन', 'सिनेमा', 'खेल', 'पार्टी', 'घुम्न',
    ],
  };

  static const _incomeKeywords = [
    'received', 'receive', 'earned', 'earn', 'salary', 'income',
    'got paid', 'refund', 'credited', 'bonus', 'deposit', 'wage',
    'freelance', 'profit', 'gave me', 'sent me',
    'पाएँ', 'पायो', 'कमाएँ', 'तलब', 'आम्दानी', 'बोनस', 'फिर्ता',
    'प्राप्त', 'दियो', 'पठायो', 'आयो', 'हात पर्यो', 'मिल्यो',
  ];

  Future<String> _getModelFilePath() async {
    final dir = await getApplicationSupportDirectory();
    return '${dir.path}/$_modelFileName';
  }

  Future<String> _getTmpFilePath() async {
    final dir = await getApplicationSupportDirectory();
    return '${dir.path}/$_tmpModelFileName';
  }

  Future<bool> checkModelInstalled() async {
    final filePath = await _getModelFilePath();
    final file = File(filePath);
    _isModelLoaded = file.existsSync() && file.lengthSync() > _minModelSizeBytes;
    if (_isModelLoaded) {
      await FlutterGemma.installModel(modelType: ModelType.gemmaIt).fromFile(filePath).install();
    }
    return _isModelLoaded;
  }

  Future<bool> hasPartialDownload() async {
    final tmpPath = await _getTmpFilePath();
    final tmpFile = File(tmpPath);
    return tmpFile.existsSync() && tmpFile.lengthSync() > 0;
  }

  void cancelDownload() {
    _cancelToken?.cancel('Download cancelled');
    _cancelToken = null;
  }

  Future<void> downloadModel({void Function(double)? onProgress}) async {
    if (_isDownloading) return;
    _isDownloading = true;
    _downloadProgress = 0.0;
    _cancelToken = dio.CancelToken();
    try {
      final filePath = await _getModelFilePath();
      final tmpPath = await _getTmpFilePath();
      final tmpFile = File(tmpPath);
      final dioClient = Dio(BaseOptions(followRedirects: true, maxRedirects: 10));
      const downloadUrl =
          'https://drive.usercontent.google.com/download?id=$_driveFileId&export=download&confirm=t';

      int existingBytes = 0;
      if (tmpFile.existsSync()) {
        existingBytes = tmpFile.lengthSync();
        if (existingBytes < _minModelSizeBytes) {
          tmpFile.deleteSync();
          existingBytes = 0;
        }
      }

      await dioClient.download(
        downloadUrl,
        tmpPath,
        options: Options(
          headers: existingBytes > 0
              ? {HttpHeaders.rangeHeader: 'bytes=$existingBytes-'}
              : null,
        ),
        cancelToken: _cancelToken,
        deleteOnError: false,
        fileAccessMode: existingBytes > 0 ? FileAccessMode.append : FileAccessMode.write,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            _downloadProgress = (received + existingBytes) / (total + existingBytes);
            onProgress?.call(_downloadProgress);
          }
        },
      );

      if (!tmpFile.existsSync() || tmpFile.lengthSync() < _minModelSizeBytes) {
        if (tmpFile.existsSync()) tmpFile.deleteSync();
        throw Exception('Download failed: file too small or invalid.');
      }

      tmpFile.renameSync(filePath);
      await FlutterGemma.installModel(modelType: ModelType.gemmaIt).fromFile(filePath).install();
      _isModelLoaded = true;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        _log.d('Download cancelled, partial file kept for resume');
        return;
      }
      rethrow;
    } finally {
      _isDownloading = false;
      _cancelToken = null;
    }
  }

  @override
  Future<ExtractedTransaction> extract(
    String text,
    List<Category> categories, {
    String language = 'en-US',
  }) async {
    if (!_isModelLoaded) throw StateError('On-device model not loaded');

    final categoryNames = categories.where((c) => c.title != null).map((c) => c.title!).toList();
    final prompt = _buildPrompt(text, categoryNames, language);
    final model = await FlutterGemma.getActiveModel(maxTokens: 1024);
    final chat = await model.createChat(modelType: ModelType.gemmaIt, temperature: 0.1);

    await chat.addQueryChunk(Message.text(text: prompt, isUser: true));

    final buffer = StringBuffer();
    await for (final response in chat.generateChatResponseAsync()) {
      if (response is TextResponse) buffer.write(response.token);
    }
    await model.close();

    _log.d('llm raw: ${buffer.toString()}');

    if (buffer.isEmpty) {
      return const ExtractedTransaction(amount: 0.0, confidence: 0.0, source: ExtractionTier.onDeviceLlm);
    }

    return _tryParseJson(buffer.toString(), categoryNames, text) ??
        const ExtractedTransaction(amount: 0.0, confidence: 0.0, source: ExtractionTier.onDeviceLlm);
  }

  static String _buildPrompt(String text, List<String> categoryNames, String language) {
    final cats = categoryNames.join(', ');
    final langBlock = language == 'ne-NP'
        ? '''The input may be Nepali, English, or both mixed together.

EXPENSE signals (isIncome=false):
  English:  spent, paid, bought, pay, cost, bill, purchase, shopping, withdraw
  Nepali formal: खर्च, तिरें, किनें, भुक्तान, बिल, शुल्क
  Nepali informal: ले गयो, लियो, उडायो, सकियो, खर्च भो, पैसा गयो, कट्यो

INCOME signals (isIncome=true):
  English:  received, earned, salary, income, bonus, refund, credited, deposit
  Nepali formal: पाएँ, कमाएँ, तलब, आम्दानी, बोनस, फिर्ता, प्राप्त
  Nepali informal: दियो, पठायो, आयो, हात पर्यो, मिल्यो

Nepali number words:
  एक=1 दुई=2 तीन=3 चार=4 पाँच=5 छ=6 सात=7 आठ=8 नौ=9 दस=10
  बीस=20 तीस=30 पचास=50 सय=100 हजार=1000 लाख=100000'''
        : '''The input is in English.

EXPENSE signals (isIncome=false):
  spent, paid, bought, pay, cost, bill, purchase, shopping, withdraw, charged

INCOME signals (isIncome=true):
  received, earned, salary, income, bonus, refund, credited, deposit, wage, freelance''';

    return '''$langBlock

Available categories: $cats

CRITICAL RULES:
1. If you cannot find a clear EXPENSE or INCOME signal word, set isIncome=null
2. If you cannot find a number/amount, set amount=0
3. amount must be a plain number only, no currency symbols
4. category must be exactly one of the listed categories, or null
5. title must be a short description of what the money was for

Reply with ONLY this JSON, nothing else:
{"title":string|null,"amount":number,"category":string|null,"isIncome":bool|null}

EXAMPLES:
Input: "I spent 500 rupees on lunch"
Output: {"title":"lunch","amount":500,"category":"Food","isIncome":false}

Input: "got salary of 50000 rs"
Output: {"title":"salary","amount":50000,"category":null,"isIncome":true}

Input: "paid 1200 for electricity"
Output: {"title":"electricity bill","amount":1200,"category":"Utilities","isIncome":false}

Input: "खाना मा 500 रुपैयाँ खर्च गरें"
Output: {"title":"खाना","amount":500,"category":"Food","isIncome":false}

Input: "तलब पाएँ पच्चीस हजार"
Output: {"title":"तलब","amount":25000,"category":null,"isIncome":true}

Input: "खाना ले गयो पाँच सय"
Output: {"title":"खाना","amount":500,"category":"Food","isIncome":false}

Input: "दाइले दुई हजार दियो"
Output: {"title":"दाइबाट पैसा","amount":2000,"category":null,"isIncome":true}

Input: "lunch मा 350 spend गरें"
Output: {"title":"lunch","amount":350,"category":"Food","isIncome":false}

Input: "boss le 5000 bonus diyо"
Output: {"title":"bonus","amount":5000,"category":null,"isIncome":true}

Input: "school fees तिरें NPR 12000"
Output: {"title":"school fees","amount":12000,"category":"Education","isIncome":false}

Input: "something happened with money"
Output: {"title":null,"amount":0,"category":null,"isIncome":null}

Input: "$text"
Output:''';
  }

  ExtractedTransaction? _tryParseJson(String raw, List<String> categoryNames, String originalText) {
    final match = RegExp(r'\{[^{}]*\}', dotAll: true).firstMatch(raw);
    if (match == null) {
      _log.w('no JSON in model response');
      return null;
    }
    try {
      final args = jsonDecode(match.group(0)!) as Map<String, dynamic>;
      return _fromArgs(args, categoryNames, originalText);
    } catch (e) {
      _log.w('JSON parse failed: $e');
      return null;
    }
  }

  ExtractedTransaction _fromArgs(
    Map<String, dynamic> args,
    List<String> categoryNames,
    String originalText,
  ) {
    var amount = _toDouble(args['amount']);
    var isIncome = _toBool(args['isIncome']);
    final rawCategory = args['category']?.toString();
    final category = _matchCategory(rawCategory, categoryNames);

    if (amount == null || amount <= 0) {
      amount = parseAmount(originalText);
    }
    if (amount != null && amount <= 0) amount = null;

    if (isIncome == null) {
      isIncome = _inferIncome(originalText);
    }

    return ExtractedTransaction(
      title: args['title']?.toString(),
      amount: amount ?? 0.0,
      categoryTitle: category,
      isIncome: isIncome,
      confidence: category != null ? 0.9 : 0.7,
      source: ExtractionTier.onDeviceLlm,
    );
  }

 String? _matchCategory(String? model, List<String> valid) {
  if (model == null) return null;

  // ── If valid list has entries, match against them ────────────
  if (valid.isNotEmpty) {
    if (valid.contains(model)) return model;
    final lower = model.toLowerCase();
    for (final v in valid) {
      if (v.toLowerCase() == lower) return v;
    }
    for (final v in valid) {
      final kws = _categoryKeywords[v] ?? [];
      for (final kw in kws) {
        if (lower.contains(kw.toLowerCase()) || model.contains(kw)) return v;
      }
    }
    String? best;
    double bestScore = 0.0;
    for (final v in valid) {
      final score = StringSimilarity.compareTwoStrings(lower, v.toLowerCase());
      if (score > bestScore && score >= 0.4) { bestScore = score; best = v; }
    }
    if (best != null) return best;
  }

  // ── Fallback: match against built-in _categoryKeywords ───────
  // This handles the case when categories list is empty
  final lower = model.toLowerCase();
  for (final entry in _categoryKeywords.entries) {
    if (entry.key.toLowerCase() == lower) return entry.key;
    for (final kw in entry.value) {
      if (lower.contains(kw.toLowerCase())) return entry.key;
    }
  }

  return model; // return as-is if nothing matched
}
  bool? _inferIncome(String text) {
    final lower = text.toLowerCase();
    for (final kw in _incomeKeywords) {
      if (lower.contains(kw) || text.contains(kw)) return true;
    }
    return null;
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().trim());
  }

  static bool? _toBool(dynamic v) {
    if (v == null) return null;
    if (v is bool) return v;
    final s = v.toString().toLowerCase();
    if (s == 'true') return true;
    if (s == 'false') return false;
    return null;
  }
}