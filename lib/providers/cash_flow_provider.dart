// lib/providers/cash_flow_provider.dart
// State management untuk catatan kas masuk/keluar

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/cash_flow.dart';
import '../services/cash_flow_service.dart';

class CashFlowProvider extends ChangeNotifier {
  final CashFlowService _service = CashFlowService();
  final _uuid = const Uuid();

  List<CashFlow> _cashFlows = [];
  int _balance = 0;
  bool _isLoading = false;

  List<CashFlow> get cashFlows => _cashFlows;
  int get balance => _balance;
  bool get isLoading => _isLoading;

  Future<void> loadCashFlows() async {
    _isLoading = true;
    notifyListeners();

    _cashFlows = await _service.getAll();
    _balance = await _service.getBalance();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addCashFlow({
    required CashFlowType type,
    required String description,
    required int amount,
  }) async {
    final cashFlow = CashFlow(
      id: _uuid.v4(),
      type: type,
      description: description,
      amount: amount,
      createdAt: DateTime.now(),
    );
    await _service.insert(cashFlow);
    await loadCashFlows();
  }

  Future<void> removeCashFlow(String id) async {
    await _service.delete(id);
    await loadCashFlows();
  }
}
