// lib/widgets/product_card.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../utils/formatters.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final isOutOfStock = product.stock <= 0;
    return Consumer<CartProvider>(
      builder: (context, cart, child) {
        final qty = cart.getQuantity(product.id);
        final isInCart = qty > 0;

        return GestureDetector(
          onTap: isOutOfStock
              ? () { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stok habis'), backgroundColor: Colors.red, duration: Duration(milliseconds: 700))); }
              : () {
                  if (qty >= product.stock) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Stok ${product.name} tidak cukup'), backgroundColor: Colors.red, duration: const Duration(milliseconds: 700)));
                    return;
                  }
                  cart.addToCart(product);
                },
          child: Opacity(
            opacity: isOutOfStock ? 0.5 : 1,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: isInCart ? const Color(0xFF7C3AED) : Colors.grey.shade200, width: isInCart ? 1.5 : 1),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4, offset: const Offset(0, 2))],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Center(child: Text(product.emoji, style: const TextStyle(fontSize: 36))),
                        // Badge unit
                        Positioned(top: 5, left: 5,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(color: const Color(0xFF1D4ED8), borderRadius: BorderRadius.circular(5)),
                            child: Text(product.unit.label, style: const TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        // Badge qty
                        if (isInCart) Positioned(top: 5, right: 5,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFF7C3AED), borderRadius: BorderRadius.circular(10)),
                            child: Text('$qty', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        if (isOutOfStock) Positioned(top: 5, right: 5,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(color: Colors.red.shade400, borderRadius: BorderRadius.circular(5)),
                            child: const Text('Habis', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(5, 0, 5, 6),
                    child: Column(children: [
                      Text(product.name, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10.5, color: Color(0xFF374151))),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: const Color(0xFF3B82F6), borderRadius: BorderRadius.circular(12)),
                        child: Text(formatRupiah(product.sellPrice), style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold)),
                      ),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
