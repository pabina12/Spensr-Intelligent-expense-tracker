import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';
import 'package:spensr/features/category/models/category.dart';

abstract class TransactionExtractionService {
  Future<ExtractedTransaction> extract(String text, List<Category> categories);
  ExtractionTier get tier;
}