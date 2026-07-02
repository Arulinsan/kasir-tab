// lib/widgets/cart_item_row.dart
// Widget satu baris item di panel keranjang (kanan)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/cart_item.dart';
import '../providers/cart_provider.dart';
import '../utils/formatters.dart';

class CartItemRow extends StatelessWidget {
  final CartItem item;

  const CartItemRow({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final exceedsStock = item.exceedsStock;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.product.name,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF374151),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rp. ${formatRupiah(item.product.sellPrice)}  •  Stok: ${item.product.stock}',
                      style: TextStyle(
                        fontSize: 11,
                        color: exceedsStock
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF9CA3AF),
                        fontWeight:
                            exceedsStock ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Satuan (x1)',
                      style: TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.keyboard_arrow_down,
                        size: 14, color: Colors.grey.shade500),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              _QtyButton(
                icon: Icons.remove,
                color: const Color(0xFF7C3AED),
                onTap: () {
                  context.read<CartProvider>().removeFromCart(item.product.id);
                },
              ),

              Container(
                width: 36,
                alignment: Alignment.center,
                child: Text(
                  '${item.quantity}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),

              _QtyButton(
                icon: Icons.add,
                color: const Color(0xFF7C3AED),
                onTap: () {
                  final cart = context.read<CartProvider>();
                  if (item.quantity >= item.product.stock) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Stok tidak cukup'),
                        backgroundColor: Colors.red,
                        duration: Duration(milliseconds: 800),
                      ),
                    );
                    return;
                  }
                  cart.addToCart(item.product);
                },
              ),

              const Spacer(),

              Text(
                'Rp  ${formatRupiah(item.totalPrice)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),

              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'delete') {
                    context
                        .read<CartProvider>()
                        .deleteFromCart(item.product.id);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline,
                            color: Colors.red, size: 16),
                        SizedBox(width: 8),
                        Text('Hapus', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
                child: const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Icon(Icons.more_vert,
                      size: 18, color: Color(0xFF9CA3AF)),
                ),
              ),
            ],
          ),

          if (exceedsStock)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Jumlah melebihi stok tersedia',
                style: TextStyle(fontSize: 10.5, color: Colors.red.shade400),
              ),
            ),

          const SizedBox(height: 10),
          Divider(color: Colors.grey.shade200, height: 1),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QtyButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }
}
