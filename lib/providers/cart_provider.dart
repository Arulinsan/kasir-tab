// lib/providers/cart_provider.dart
// =====================================================
// STATE MANAGEMENT DENGAN PROVIDER
// =====================================================
//
// Provider adalah salah satu cara paling populer untuk
// mengelola state (data) di Flutter.
//
// Konsep dasar:
// 1. ChangeNotifier  → Kelas yang menyimpan data & logika
// 2. notifyListeners → Memberitahu UI untuk rebuild
// 3. Provider.of<T>  → Mengambil data dari mana saja
// 4. Consumer<T>     → Widget yang otomatis rebuild saat data berubah
//
// CartProvider sekarang juga bertanggung jawab untuk:
// - Menyimpan transaksi ke SQLite saat pembayaran selesai
// - Menyediakan data struk (TransactionModel) untuk dicetak
// =====================================================

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart';
import '../models/cart_item.dart';
import '../models/transaction.dart';
import '../services/transaction_service.dart';

class CartProvider extends ChangeNotifier {
  final TransactionService _trxService = TransactionService();
  final _uuid = const Uuid();

  // ---- DATA (State) ----
  final Map<String, CartItem> _items = {};
  double _discount = 0.05; // 5%
  double _tax = 0.11;      // 11%
  double _adjustment = 0;
  String _cashier = 'Agus Prawoto Hadi';

  // ---- GETTER (Cara baca data dari luar) ----

  List<CartItem> get cartItems => _items.values.toList();
  bool get isEmpty => _items.isEmpty;

  String get cashier => _cashier;
  double get discount => _discount;
  double get tax => _tax;
  double get adjustment => _adjustment;

  // Hitung sub-total (sebelum diskon & pajak)
  int get subTotal {
    int total = 0;
    for (var item in _items.values) {
      total += item.totalPrice;
    }
    return total;
  }

  int get discountAmount => (subTotal * _discount).round();
  int get taxAmount => ((subTotal - discountAmount) * _tax).round();

  int get grandTotal =>
      subTotal - discountAmount + taxAmount + _adjustment.round();

  int get totalItemCount =>
      _items.values.fold(0, (sum, item) => sum + item.quantity);

  // Cek apakah ada item yang quantity-nya melebihi stok tersedia
  bool get hasStockIssue => _items.values.any((item) => item.exceedsStock);

  int getQuantity(String productId) {
    return _items[productId]?.quantity ?? 0;
  }

  // ---- AKSI (Fungsi untuk mengubah data) ----

  void addToCart(Product product) {
    if (_items.containsKey(product.id)) {
      _items[product.id]!.quantity++;
    } else {
      _items[product.id] = CartItem(product: product);
    }
    notifyListeners();
  }

  void removeFromCart(String productId) {
    if (!_items.containsKey(productId)) return;

    if (_items[productId]!.quantity > 1) {
      _items[productId]!.quantity--;
    } else {
      _items.remove(productId);
    }
    notifyListeners();
  }

  void deleteFromCart(String productId) {
    _items.remove(productId);
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _adjustment = 0;
    notifyListeners();
  }

  void setCashier(String name) {
    _cashier = name;
    notifyListeners();
  }

  void setDiscount(double value) {
    _discount = value;
    notifyListeners();
  }

  void setTax(double value) {
    _tax = value;
    notifyListeners();
  }

  void setAdjustment(double value) {
    _adjustment = value;
    notifyListeners();
  }

  // ---- PEMBAYARAN ----
  //
  // Memproses pembayaran: membuat objek TransactionModel,
  // menyimpannya ke SQLite (lewat TransactionService), lalu
  // mengembalikan objek tersebut supaya bisa ditampilkan di
  // layar struk.
  Future<TransactionModel> processPayment({
    required PayMethod method,
    required int amountPaid,
  }) async {
    final invoiceNo = await _trxService.generateInvoiceNo();
    final now = DateTime.now();

    final items = _items.values
        .map((ci) => TransactionItem(
              productId: ci.product.id,
              productName: ci.product.name,
              price: ci.product.sellPrice,
              quantity: ci.quantity,
              total: ci.totalPrice,
            ))
        .toList();

    final trx = TransactionModel(
      id: _uuid.v4(),
      invoiceNo: invoiceNo,
      cashier: _cashier,
      subTotal: subTotal,
      discountPercent: _discount,
      discountAmount: discountAmount,
      taxPercent: _tax,
      taxAmount: taxAmount,
      adjustment: _adjustment.round(),
      grandTotal: grandTotal,
      payMethod: method,
      amountPaid: amountPaid,
      changeAmount: amountPaid - grandTotal,
      createdAt: now,
      items: items,
    );

    await _trxService.saveTransaction(trx);

    // Setelah tersimpan, kosongkan keranjang untuk transaksi berikutnya
    clearCart();

    return trx;
  }

  // Map productId → quantity terjual (dipakai ProductProvider untuk
  // update stok di memori tanpa reload seluruh database)
  Map<String, int> get soldQuantitiesSnapshot {
    return {for (var item in _items.values) item.product.id: item.quantity};
  }
}
