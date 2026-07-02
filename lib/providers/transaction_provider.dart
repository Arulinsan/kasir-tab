// lib/providers/transaction_provider.dart
// =====================================================
// TRANSACTION PROVIDER
// =====================================================
// Mengelola riwayat transaksi (invoice) yang sudah
// tersimpan di database, untuk ditampilkan di tab Invoice
// dan untuk ringkasan di tab Rekap.
// =====================================================

import 'package:flutter/foundation.dart';
import '../models/transaction.dart';
import '../services/transaction_service.dart';

class TransactionProvider extends ChangeNotifier {
  final TransactionService _service = TransactionService();

  List<TransactionModel> _transactions = [];
  bool _isLoading = false;
  int _todayTrxCount = 0;
  int _todayOmzet = 0;

  List<TransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;
  int get todayTrxCount => _todayTrxCount;
  int get todayOmzet => _todayOmzet;

  Future<void> loadTransactions() async {
    _isLoading = true;
    notifyListeners();

    _transactions = await _service.getAllTransactions();
    final summary = await _service.getTodaySummary();
    _todayTrxCount = summary['trxCount'] ?? 0;
    _todayOmzet = summary['totalOmzet'] ?? 0;

    _isLoading = false;
    notifyListeners();
  }

  Future<TransactionModel?> getDetail(String id) {
    return _service.getTransactionDetail(id);
  }
}
