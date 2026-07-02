// lib/models/cart_item.dart
// Model untuk item di keranjang belanja

import 'product.dart';

class CartItem {
  final Product product;
  int quantity;

  CartItem({
    required this.product,
    this.quantity = 1,
  });

  // Hitung total harga item ini
  int get totalPrice => product.price * quantity;

  // Cek apakah quantity sudah melebihi stok yang tersedia
  bool get exceedsStock => quantity > product.stock;
}
