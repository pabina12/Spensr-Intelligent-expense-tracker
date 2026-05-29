import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:spensr/config/api_config.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/services/token_service.dart';

class TransactionService extends ChangeNotifier {
  List<TransactionModel> _transactions = [];
  List<TransactionModel> get transactions => _transactions;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  DateTime _lastUpdated = DateTime.now();
  DateTime get lastUpdated => _lastUpdated;

  final StreamController<List<TransactionModel>> _transactionsStreamController =
      StreamController<List<TransactionModel>>.broadcast();
  Stream<List<TransactionModel>> get transactionsStream =>
      _transactionsStreamController.stream;

  String? _error;
  String? get error => _error;
  VoidCallback? onTransactionsUpdated;

  // ── Constructor: load cache immediately, then fetch from network ──────────
  TransactionService() {
    _loadCacheFirst().then((_) => fetchTransactions());
  }

  // ── Load cache before network so UI shows data instantly ─────────────────
  Future<void> _loadCacheFirst() async {
    try {
      final String? userEmail = await TokenService.getUserEmail();
      if (userEmail == null || userEmail.isEmpty) return;

      final box = await Hive.openBox('transaction_service_cache');
      final cached = box.get('txns_$userEmail');
      if (cached != null) {
        final List<dynamic> data = json.decode(cached);
        _transactions = data.map((e) => TransactionModel.fromJson(e)).toList();
        _transactions.sort((a, b) {
          final aDate = a.createdAt ?? DateTime(0);
          final bDate = b.createdAt ?? DateTime(0);
          return bDate.compareTo(aDate);
        });
        _transactionsStreamController.add(_transactions);
        notifyListeners();
        debugPrint('✅ Cache preloaded: ${_transactions.length} transactions');
      }
    } catch (e) {
      debugPrint('Cache preload error: $e');
    }
  }

  void clearData() {
    _transactions = [];
    _error = null;
    _transactionsStreamController.add([]);
    notifyListeners();
  }

  void clearTransactions() {
    clearData();
  }

  // ── Fetch transactions: network first, fallback to cache ─────────────────
  Future<void> fetchTransactions() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final String? userEmail = await TokenService.getUserEmail();

      if (userEmail == null || userEmail.isEmpty) {
        _error = "User not logged in";
        _transactions = [];
        _transactionsStreamController.add([]);
        return;
      }

      // ── Try network first ──────────────────────────────────────────────
      try {
        final response = await http.get(
          Uri.parse('${ApiConfig.transactions}?email=$userEmail'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ).timeout(const Duration(seconds: 8));

        if (response.statusCode == 200) {
          final List<dynamic> data = json.decode(response.body);
          _transactions = data.map((e) => TransactionModel.fromJson(e)).toList();

          _transactions.sort((a, b) {
            final aDate = a.createdAt ?? DateTime(0);
            final bDate = b.createdAt ?? DateTime(0);
            return bDate.compareTo(aDate);
          });

          // ── Save to cache ────────────────────────────────────────────
          final box = await Hive.openBox('transaction_service_cache');
          await box.put('txns_$userEmail', response.body);
          debugPrint('✅ TransactionService: cached ${_transactions.length} transactions');

          _lastUpdated = DateTime.now();
          _transactionsStreamController.add(_transactions);
          _error = null;
        } else {
          _error = 'Failed to load transactions: ${response.statusCode}';
        }

      } catch (networkError) {
        // ── Offline: load from cache ─────────────────────────────────
        debugPrint('📦 TransactionService offline, loading from cache');
        final box = await Hive.openBox('transaction_service_cache');
        final String? userEmail2 = await TokenService.getUserEmail();
        final cached = box.get('txns_$userEmail2');

        if (cached != null) {
          final List<dynamic> data = json.decode(cached);
          _transactions = data.map((e) => TransactionModel.fromJson(e)).toList();

          _transactions.sort((a, b) {
            final aDate = a.createdAt ?? DateTime(0);
            final bDate = b.createdAt ?? DateTime(0);
            return bDate.compareTo(aDate);
          });

          _transactionsStreamController.add(_transactions);
          _error = null;
          debugPrint('✅ TransactionService: loaded ${_transactions.length} from cache');
        } else {
          // Only clear if we don't already have data from _loadCacheFirst
          if (_transactions.isEmpty) {
            _error = 'You are offline and no cached data is available.';
            _transactionsStreamController.add([]);
          }
          debugPrint('⚠️ TransactionService: no cache available');
        }
      }

    } finally {
      _isLoading = false;
      notifyListeners();
      onTransactionsUpdated?.call(); 
    }
  }

  // ── Add transaction: online saves to server, offline queues locally ───────
  Future<bool> addTransaction({
    required String title,
    required double amount,
    required String category,
    required String emoji,
    required bool isIncome,
  }) async {
    final String? userEmail = (await TokenService.getUserEmail()) ??
        FirebaseAuth.instance.currentUser?.email;

    if (userEmail == null || userEmail.isEmpty) {
      _error = "Session expired. Please login again.";
      notifyListeners();
      return false;
    }

    final transactionData = {
      'email': userEmail,
      'title': title,
      'amount': amount,
      'category': category,
      'emoji': emoji,
      'isIncome': isIncome,
      'createdAt': DateTime.now().toIso8601String(),
    };

    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse(ApiConfig.transactions),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(transactionData),
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 201 || response.statusCode == 200) {
        await fetchTransactions();
        return true;
      } else {
        _error = 'Failed to add transaction: ${response.statusCode}';
        return false;
      }

    } catch (e) {
      // ── Offline: save to pending queue + show optimistically ──────────
      debugPrint('📦 Offline: saving transaction to pending queue');
      await _saveToPendingQueue(transactionData);

      final tempTransaction = TransactionModel(
        id: 'pending_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        amount: amount,
        category: category,
        emoji: emoji,
        isIncome: isIncome,
        createdAt: DateTime.now(),
      );

      _transactions.insert(0, tempTransaction);
      _transactionsStreamController.add(_transactions);
      notifyListeners();

      return true;

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Save failed transaction to pending queue ──────────────────────────────
  Future<void> _saveToPendingQueue(Map<String, dynamic> data) async {
    final box = await Hive.openBox('pending_transactions');
    final List pending = box.get('queue', defaultValue: <dynamic>[]) as List;
    pending.add(jsonEncode(data));
    await box.put('queue', pending);
    debugPrint('📝 Pending queue size: ${pending.length}');
  }

  // ── Sync pending transactions when back online ────────────────────────────
Future<void> syncPendingTransactions() async {
  final box = await Hive.openBox('pending_transactions');
  final List pending = box.get('queue', defaultValue: <dynamic>[]) as List;

  if (pending.isEmpty) return;
  debugPrint('🔄 Syncing ${pending.length} pending transactions...');

  final List failed = [];

  for (final item in pending) {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.transactions),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: item,
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 201 || response.statusCode == 200) {
        debugPrint('✅ Synced pending transaction');
      } else {
        failed.add(item);
      }
    } catch (e) {
      failed.add(item);
    }
  }

  await box.put('queue', failed);

  // ── Always refresh from server after sync attempt ─────────
  await fetchTransactions();
  debugPrint('✅ Sync complete, refreshed from server');
}
  // ── Helpers ───────────────────────────────────────────────────────────────
  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  List<TransactionModel> getTransactionsForDay(DateTime day) {
    return _transactions.where((tx) {
      final created = tx.createdAt;
      return created != null && _isSameDay(created, day);
    }).toList();
  }

  List<TransactionModel> getTransactionsForDateRange(
      DateTime startDate, DateTime endDate) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);

    return _transactions.where((tx) {
      final created = tx.createdAt;
      return created != null &&
          (created.isAtSameMomentAs(start) || created.isAfter(start)) &&
          (created.isAtSameMomentAs(end) || created.isBefore(end));
    }).toList();
  }

  double getTotalExpenseForDateRange(DateTime startDate, DateTime endDate) {
    return getTransactionsForDateRange(startDate, endDate)
        .where((tx) => !(tx.isIncome ?? false))
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
  }

  double getTotalIncomeForDateRange(DateTime startDate, DateTime endDate) {
    return getTransactionsForDateRange(startDate, endDate)
        .where((tx) => tx.isIncome ?? false)
        .fold(0.0, (sum, tx) => sum + (tx.amount ?? 0));
  }

  List<TransactionModel> getTransactionsForToday() {
    return getTransactionsForDay(DateTime.now());
  }

  double getTodayExpense() =>
      getTotalExpenseForDateRange(DateTime.now(), DateTime.now());
  double getTodayIncome() =>
      getTotalIncomeForDateRange(DateTime.now(), DateTime.now());

  List<TransactionModel> getRecentTransactions({int limit = 5}) {
    return _transactions.take(limit).toList();
  }

  Map<String, double> getCategoryExpenses(
      DateTime startDate, DateTime endDate) {
    final transactions = getTransactionsForDateRange(startDate, endDate);
    final categoryMap = <String, double>{};

    for (var tx in transactions) {
      if (!(tx.isIncome ?? false) && tx.category != null) {
        final category = tx.category!;
        final amount = tx.amount ?? 0;
        categoryMap[category] = (categoryMap[category] ?? 0) + amount;
      }
    }
    return categoryMap;
  }

  @override
  void dispose() {
    _transactionsStreamController.close();
    super.dispose();
  }
}