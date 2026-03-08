import 'package:injectable/injectable.dart';
import 'package:string_similarity/string_similarity.dart';

// Ensure this path matches your project structure
import 'package:spensr/features/category/models/category.dart';
import 'package:spensr/core/services/voice_transaction/extraction/transaction_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';

@LazySingleton()
class RuleBasedExtractionService implements TransactionExtractionService {
  static const _expenseKeywords = [
    'spent', 'paid', 'bought', 'cost', 'charged', 'expense', 
    'bill', 'payment', 'pay', 'purchase', 'shopping',
  ];

  static const _incomeKeywords = [
    'received', 'earned', 'salary', 'income', 'got paid', 
    'refund', 'credited', 'bonus', 'deposit', 'wage', 'freelance',
  ];

  static const _noiseWords = [
    'on', 'for', 'the', 'a', 'an', 'of', 'in', 'to', 'from', 
    'my', 'i', 'and', 'with', 'at', 'just', 'about', 'around', 
    'some', 'today', 'yesterday',
  ];

  static final _amountRegex = RegExp(
    r'(?:[\$₹£€¥])\s*(\d+[\.,]?\d*)|(\d+[\.,]?\d*)\s*(?:dollars?|rupees?|rs\.?|npr|usd|gbp|eur|bucks?)?',
    caseSensitive: false,
  );

  @override
  ExtractionTier get tier => ExtractionTier.ruleBased;

  @override
  Future<ExtractedTransaction> extract(
    String text,
    List<Category> categories,
  ) async {
    final lowerText = text.toLowerCase().trim();
    double confidence = 0.0;

    // 1. Extract amount
    final amountResult = _extractAmount(lowerText);
    final amount = amountResult.amount;
    if (amount != null) confidence += 0.35;

    // 2. Detect income/expense
    final typeResult = _detectTransactionType(lowerText);
    final isIncome = typeResult.isIncome;
    if (typeResult.hasKeyword) confidence += 0.2;

    // 3. Clean string for Category & Title matching
    final cleanedForMatching = _removeMatched(
      lowerText,
      amountResult.matchedString,
      typeResult.matchedKeywords,
    );

    // 4. Match category
    final categoryResult = _matchCategory(cleanedForMatching, categories);
    if (categoryResult.categoryTitle != null && categoryResult.score >= 0.5) {
      confidence += 0.25;
    }

    // 5. Extract title
    final title = _generateSmartTitle(
      cleanedForMatching,
      categoryResult.matchedToken,
    );
    if (title != null && title.isNotEmpty) confidence += 0.2;

    return ExtractedTransaction(
      title: title ?? _capitalize(cleanedForMatching),
      amount: amount,
      categoryTitle: categoryResult.categoryTitle,
      isIncome: isIncome,
      confidence: confidence,
      source: ExtractionTier.ruleBased,
    );
  }

  String? _generateSmartTitle(String text, String? categoryToken) {
    String processed = text;
    
    if (categoryToken != null) {
      processed = processed.replaceFirst(categoryToken, ' ');
    }

    final words = processed
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 1 && !_noiseWords.contains(w))
        .toList();

    if (words.isEmpty) return _capitalize(categoryToken);

    return _capitalize(words.join(' ').trim());
  }

  String? _capitalize(String? s) {
    if (s == null || s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  _AmountResult _extractAmount(String text) {
    final match = _amountRegex.firstMatch(text);
    if (match == null) return const _AmountResult(null, '');

    final numStr = (match.group(1) ?? match.group(2) ?? '').replaceAll(',', '');
    final amount = double.tryParse(numStr);
    return _AmountResult(amount, match.group(0) ?? '');
  }

  _TypeResult _detectTransactionType(String text) {
    final matchedKeywords = <String>[];

    for (final keyword in _incomeKeywords) {
      if (text.contains(keyword)) {
        return _TypeResult(true, true, [keyword]);
      }
    }
    for (final keyword in _expenseKeywords) {
      if (text.contains(keyword)) {
        matchedKeywords.add(keyword);
      }
    }

    if (matchedKeywords.isNotEmpty) {
      return _TypeResult(false, true, matchedKeywords);
    }

    return const _TypeResult(false, false, []);
  }

  String _removeMatched(
    String text,
    String amountMatch,
    List<String> keywords,
  ) {
    var result = text;
    if (amountMatch.isNotEmpty) {
      result = result.replaceFirst(amountMatch, ' ');
    }
    for (final keyword in keywords) {
      result = result.replaceFirst(keyword, ' ');
    }
    return result.trim();
  }

  _CategoryResult _matchCategory(String text, List<Category> categories) {
    if (categories.isEmpty || text.isEmpty) {
      return const _CategoryResult(null, 0.0, null);
    }

    final tokens = text
        .split(RegExp(r'\s+'))
        .where((t) => t.length > 1 && !_noiseWords.contains(t))
        .toList();

    if (tokens.isEmpty) return const _CategoryResult(null, 0.0, null);

    String? bestCategory;
    double bestScore = 0.0;
    String? bestToken;

    for (final category in categories) {
      final catTitle = category.title?.toLowerCase();
      if (catTitle == null) continue;

      if (text.contains(catTitle)) {
        return _CategoryResult(category.title, 1.0, catTitle);
      }

      for (final token in tokens) {
        final score = StringSimilarity.compareTwoStrings(token, catTitle);
        if (score > bestScore && score >= 0.4) {
          bestScore = score;
          bestCategory = category.title;
          bestToken = token;
        }
      }
    }

    return _CategoryResult(bestCategory, bestScore, bestToken);
  }
}

// Internal Helper Classes
class _AmountResult {
  final double? amount;
  final String matchedString;
  const _AmountResult(this.amount, this.matchedString);
}

class _TypeResult {
  final bool isIncome;
  final bool hasKeyword;
  final List<String> matchedKeywords;
  const _TypeResult(this.isIncome, this.hasKeyword, this.matchedKeywords);
}

class _CategoryResult {
  final String? categoryTitle;
  final double score;
  final String? matchedToken;
  const _CategoryResult(this.categoryTitle, this.score, this.matchedToken);
}