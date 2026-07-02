// lib/services/transaction_service.dart
// Service untuk menyimpan & mengambil riwayat transaksi (invoice)

import 'package:sqflite/sqflite.dart';
import '../database/db_helper.dart';
import '../models/transaction.dart';

class TransactionService {
  final _db = DBHelper.instance;

  // Simpan transaksi baru beserta semua item-nya
  // Menggunakan `batch` agar semua insert berjalan sebagai satu unit
  // (jika salah satu gagal, transaksi tidak setengah-tersimpan)
  Future<void> saveTransaction(TransactionModel trx) async {
    final db = await _db.database;

    await db.transaction((txn) async {
      await txn.insert(
        'transactions',
        trx.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      final batch = txn.batch();
      for (final item in trx.items) {
        batch.insert('transaction_items', item.toMap(trx.id));
      }
      await batch.commit(noResult: true);

      // Kurangi stok tiap produk yang terjual
      for (final item in trx.items) {
        await txn.rawUpdate(
          'UPDATE products SET stock = stock - ? WHERE id = ?',
          [item.quantity, item.productId],
        );
      }
    });
  }

  // Ambil daftar transaksi (header saja), terbaru di atas
  Future<List<TransactionModel>> getAllTransactions() async {
    final db = await _db.database;
    final result = await db.query(
      'transactions',
      orderBy: 'created_at DESC',
    );
    return result.map((e) => TransactionModel.fromMap(e)).toList();
  }

  // Ambil satu transaksi lengkap dengan item-nya (untuk cetak struk ulang)
  Future<TransactionModel?> getTransactionDetail(String id) async {
    final db = await _db.database;

    final headerResult =
        await db.query('transactions', where: 'id = ?', whereArgs: [id]);
    if (headerResult.isEmpty) return null;

    final itemResult = await db.query(
      'transaction_items',
      where: 'transaction_id = ?',
      whereArgs: [id],
    );

    final items = itemResult.map((e) => TransactionItem.fromMap(e)).toList();
    return TransactionModel.fromMap(headerResult.first, items: items);
  }

  // Hitung nomor invoice berikutnya, format: INV-20260621-0001
  Future<String> generateInvoiceNo() async {
    final db = await _db.database;
    final today = DateTime.now();
    final datePart =
        '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';

    final result = await db.rawQuery(
      "SELECT COUNT(*) as count FROM transactions WHERE invoice_no LIKE 'INV-$datePart-%'",
    );
    final count = Sqflite.firstIntValue(result) ?? 0;
    final nextNumber = (count + 1).toString().padLeft(4, '0');
    return 'INV-$datePart-$nextNumber';
  }

  // Statistik ringkas: total omzet hari ini & jumlah transaksi
  Future<Map<String, int>> getTodaySummary() async {
    final db = await _db.database;
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);

    final result = await db.rawQuery(
      "SELECT COUNT(*) as trxCount, COALESCE(SUM(grand_total), 0) as totalOmzet "
      "FROM transactions WHERE created_at LIKE '$todayStr%'",
    );

    final row = result.first;
    return {
      'trxCount': row['trxCount'] as int,
      'totalOmzet': row['totalOmzet'] as int,
    };
  }
}
