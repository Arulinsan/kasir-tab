// lib/services/product_service.dart
import '../database/db_helper.dart';
import '../models/product.dart';

class ProductService {
  final _db = DBHelper.instance;

  Future<List<Product>> getAllProducts() async {
    final db = await _db.database;
    final result = await db.query('products', orderBy: 'group_name ASC, name ASC');
    return result.map((e) => Product.fromMap(e)).toList();
  }

  Future<void> insertProduct(Product product) async {
    final db = await _db.database;
    await db.insert('products', {
      ...product.toMap(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateProduct(Product product) async {
    final db = await _db.database;
    await db.update('products', product.toMap(), where: 'id = ?', whereArgs: [product.id]);
  }

  Future<void> deleteProduct(String id) async {
    final db = await _db.database;
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> reduceStock(String productId, int qty) async {
    final db = await _db.database;
    await db.rawUpdate('UPDATE products SET stock = stock - ? WHERE id = ?', [qty, productId]);
  }

  // Statistik ringkas untuk header
  Future<Map<String, dynamic>> getStats() async {
    final db = await _db.database;
    final result = await db.rawQuery('''
      SELECT 
        COUNT(*) as total,
        SUM(CASE WHEN stock <= min_stock AND stock > 0 THEN 1 ELSE 0 END) as low_stock,
        SUM(CASE WHEN stock = 0 THEN 1 ELSE 0 END) as out_of_stock,
        SUM(stock * buy_price) as total_modal,
        SUM(stock * sell_price) as total_nilai
      FROM products
    ''');
    return result.first;
  }
}
