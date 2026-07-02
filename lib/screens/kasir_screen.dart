// lib/screens/kasir_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';
import '../utils/formatters.dart';
import '../widgets/product_card.dart';
import '../widgets/cart_item_row.dart';
import 'payment_screen.dart';

class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});
  @override State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  int _currentPage = 1;
  String _searchQuery = '';
  ProductGroup? _filterGroup;
  final _searchController = TextEditingController();
  static const int _itemsPerPage = 8;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ProductProvider>();
      if (provider.products.isEmpty) provider.loadProducts();
    });
  }

  @override
  void dispose() { _searchController.dispose(); super.dispose(); }

  List<Product> _filteredProducts(List<Product> all) {
    return all.where((p) {
      final matchSearch = _searchQuery.isEmpty ||
          p.name.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchGroup = _filterGroup == null || p.group == _filterGroup;
      return matchSearch && matchGroup;
    }).toList();
  }

  List<Product> _pagedProducts(List<Product> filtered) {
    final start = (_currentPage - 1) * _itemsPerPage;
    final end = (start + _itemsPerPage).clamp(0, filtered.length);
    if (start >= filtered.length) return [];
    return filtered.sublist(start, end);
  }

  int _totalPages(int len) => (len / _itemsPerPage).ceil().clamp(1, 99);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: _buildProductPanel()),
        Container(width: 1, color: Colors.grey.shade200),
        Expanded(flex: 2, child: _buildCartPanel()),
      ],
    );
  }

  Widget _buildProductPanel() {
    return Consumer<ProductProvider>(
      builder: (context, productProvider, _) {
        final filtered = _filteredProducts(productProvider.products);
        final paged = _pagedProducts(filtered);
        final totalPages = _totalPages(filtered.length);
        final groups = productProvider.availableGroups;

        return Column(
          children: [
            // ── Search bar ──
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Row(children: [
                Expanded(child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() { _searchQuery = val; _currentPage = 1; }),
                  decoration: InputDecoration(
                    hintText: 'Cari barang...',
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                    prefixIcon: Icon(Icons.search, color: Colors.grey.shade400, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(icon: const Icon(Icons.close, size: 16), onPressed: () { _searchController.clear(); setState(() { _searchQuery = ''; _currentPage = 1; }); })
                        : null,
                    filled: true, fillColor: const Color(0xFFF9FAFB),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF7C3AED))),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  ),
                )),
                const SizedBox(width: 8),
                _IconBtn(icon: Icons.refresh, onTap: () => productProvider.loadProducts()),
              ]),
            ),

            // ── Filter grup ──
            if (groups.isNotEmpty)
              Container(
                color: Colors.white,
                height: 38,
                padding: const EdgeInsets.only(bottom: 6),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    _groupChip(null, '🔍 Semua', groups),
                    ...groups.map((g) => _groupChip(g, '${g.emoji} ${g.label}', groups)),
                  ],
                ),
              ),

            // Divider
            Container(height: 1, color: Colors.grey.shade100),

            // ── Grid produk ──
            Expanded(
              child: productProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : paged.isEmpty
                      ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Text('🔍', style: TextStyle(fontSize: 40)),
                          const SizedBox(height: 8),
                          Text('Tidak ada produk', style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
                        ]))
                      : Padding(
                          padding: const EdgeInsets.all(10),
                          child: GridView.builder(
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4, childAspectRatio: 0.82,
                              crossAxisSpacing: 10, mainAxisSpacing: 10,
                            ),
                            itemCount: paged.length,
                            itemBuilder: (ctx, i) => ProductCard(product: paged[i]),
                          ),
                        ),
            ),

            // ── Paginasi ──
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _PageBtn(label: '‹', enabled: _currentPage > 1, onTap: () => setState(() => _currentPage--)),
                  const SizedBox(width: 4),
                  ...List.generate(totalPages, (i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: _PageBtn(label: '${i + 1}', enabled: true, isActive: _currentPage == i + 1,
                        onTap: () => setState(() => _currentPage = i + 1)),
                  )),
                  const SizedBox(width: 4),
                  _PageBtn(label: '›', enabled: _currentPage < totalPages, onTap: () => setState(() => _currentPage++)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _groupChip(ProductGroup? group, String label, List<ProductGroup> all) {
    final isActive = _filterGroup == group;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: () => setState(() { _filterGroup = group; _currentPage = 1; }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF1D4ED8) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isActive ? const Color(0xFF1D4ED8) : Colors.grey.shade300),
          ),
          child: Text(label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                  color: isActive ? Colors.white : Colors.grey.shade600)),
        ),
      ),
    );
  }

  Widget _buildCartPanel() {
    return Container(
      color: Colors.white,
      child: Column(children: [
        // Header keranjang
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Colors.grey.shade100))),
          child: Row(children: [
            const Icon(Icons.person_outline, size: 18, color: Color(0xFF6B7280)),
            const SizedBox(width: 6),
            const Text('Umum', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1F2937))),
            const Spacer(),
            Consumer<CartProvider>(
              builder: (ctx, cart, _) => _IconBtn(
                icon: Icons.delete_sweep_outlined, color: Colors.pink.shade300,
                onTap: cart.isEmpty ? null : () => _confirmClearCart(context, cart)),
            ),
          ]),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _buildCashierRow(),
              const SizedBox(height: 12),
              Divider(color: Colors.grey.shade100),
              const SizedBox(height: 8),
              Consumer<CartProvider>(
                builder: (ctx, cart, _) {
                  if (cart.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: Column(children: [
                        Icon(Icons.shopping_cart_outlined, size: 40, color: Colors.grey.shade300),
                        const SizedBox(height: 8),
                        Text('Keranjang kosong\nKlik produk untuk menambahkan',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
                      ])),
                    );
                  }
                  return Column(children: cart.cartItems.map((item) => CartItemRow(item: item)).toList());
                },
              ),
            ]),
          ),
        ),
        _buildTotalPanel(),
      ]),
    );
  }

  Widget _buildCashierRow() {
    final cashiers = ['Agus Prawoto Hadi', 'Budi Santoso', 'Siti Rahayu'];
    return Consumer<CartProvider>(
      builder: (ctx, cart, _) => Row(children: [
        const Text('Petugas', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF374151))),
        const Spacer(),
        DropdownButton<String>(
          value: cart.cashier, underline: const SizedBox(),
          style: const TextStyle(fontSize: 12, color: Color(0xFF374151)),
          items: cashiers.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (val) { if (val != null) cart.setCashier(val); },
        ),
        const SizedBox(width: 8),
        Text(formatDate(DateTime.now()), style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
      ]),
    );
  }

  Widget _buildTotalPanel() {
    return Consumer<CartProvider>(
      builder: (ctx, cart, _) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade100))),
        child: Column(children: [
          _SummaryRow(label: 'Sub Total', value: 'Rp  ${formatRupiah(cart.subTotal)}', isBold: true),
          const SizedBox(height: 5),
          _SummaryRow(label: 'Diskon', value: '${(cart.discount * 100).toStringAsFixed(0)}%', valueColor: Colors.green),
          const SizedBox(height: 5),
          _SummaryRow(label: 'Pajak', value: '${(cart.tax * 100).toStringAsFixed(0)}%'),
          Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Divider(color: Colors.grey.shade200)),
          _SummaryRow(
            label: 'Total', value: 'Rp  ${formatRupiah(cart.grandTotal)}', isBold: true,
            labelColor: const Color(0xFF7C3AED), valueColor: const Color(0xFF7C3AED), fontSize: 15,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 48,
            child: ElevatedButton(
              onPressed: cart.isEmpty ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentScreen())),
              style: ElevatedButton.styleFrom(
                backgroundColor: cart.isEmpty ? Colors.grey.shade300 : const Color(0xFF22C55E),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              child: Text(
                cart.isEmpty ? 'Bayar' : 'Bayar Rp ${formatRupiah(cart.grandTotal)}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  void _confirmClearCart(BuildContext context, CartProvider cart) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Kosongkan Keranjang?'),
        content: const Text('Semua item di keranjang akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () { cart.clearCart(); Navigator.pop(ctx); },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
  }
}

// ── Helper widgets ──
class _IconBtn extends StatelessWidget {
  final IconData icon; final Color? color; final VoidCallback? onTap;
  const _IconBtn({required this.icon, this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(8), color: Colors.white),
        child: Icon(icon, size: 18, color: onTap == null ? Colors.grey.shade300 : (color ?? Colors.grey.shade600)),
      ),
    );
  }
}

class _PageBtn extends StatelessWidget {
  final String label; final bool enabled; final bool isActive; final VoidCallback onTap;
  const _PageBtn({required this.label, required this.enabled, this.isActive = false, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF3B82F6) : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isActive ? const Color(0xFF3B82F6) : Colors.grey.shade300),
        ),
        child: Text(label, style: TextStyle(fontSize: 12,
            color: isActive ? Colors.white : enabled ? const Color(0xFF374151) : Colors.grey.shade300)),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label, value; final bool isBold; final Color? labelColor, valueColor; final double fontSize;
  const _SummaryRow({required this.label, required this.value, this.isBold = false, this.labelColor, this.valueColor, this.fontSize = 13});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: fontSize, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: labelColor ?? const Color(0xFF374151))),
        Text(value, style: TextStyle(fontSize: fontSize, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: valueColor ?? const Color(0xFF374151))),
      ],
    );
  }
}
