import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';

abstract class TransactionExtractionService {
  Future<ExtractedTransaction> extract(String text, List<Category> categories);
  ExtractionTier get tier;
}