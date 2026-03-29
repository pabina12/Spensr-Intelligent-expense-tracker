import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';

// AFTER
abstract class TransactionExtractionService {
  Future<ExtractedTransaction> extract(
    String text,
    List<Category> categories, {
    String language,
  });
  ExtractionTier get tier;
}