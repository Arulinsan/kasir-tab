// lib/services/cash_flow_service.dart
// Service untuk catatan kas masuk/keluar

import '../database/db_helper.dart';
import '../models/cash_flow.dart';

class CashFlowService {
  final _db = DBHelper.instance;

  Future<List<CashFlow>> getAll() async {
    final db = await _db.database;
    final result = await db.query('cash_flows', orderBy: 'created_at DESC');
    return result.map((e) => CashFlow.fromMap(e)).toList();
  }

  Future<void> insert(CashFlow cashFlow) async {
    final db = await _db.database;
    await db.insert('cash_flows', cashFlow.toMap());
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('cash_flows', where: 'id = ?', whereArgs: [id]);
  }

  // Saldo kas = total masuk - total keluar (kas non-penjualan saja)
  Future<int> getBalance() async {
    final db = await _db.database;
    final result = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'Kas Masuk' THEN amount ELSE 0 END), 0) -
        COALESCE(SUM(CASE WHEN type = 'Kas Keluar' THEN amount ELSE 0 END), 0)
        as balance
      FROM cash_flows
    ''');
    return result.first['balance'] as int;
  }
}
