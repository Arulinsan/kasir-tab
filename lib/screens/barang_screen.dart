// lib/screens/barang_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';
import '../utils/formatters.dart';

// ─────────────────────────────────────────────
// ENUM sort
// ─────────────────────────────────────────────
enum SortBy {
  name,
  stokTinggi,
  stokRendah,
  hargaJualTinggi,
  hargaJualRendah,
  marginTinggi,
}

extension SortByLabel on SortBy {
  String get label {
    switch (this) {
      case SortBy.name:
        return 'Nama A-Z';
      case SortBy.stokTinggi:
        return 'Stok Terbanyak';
      case SortBy.stokRendah:
        return 'Stok Tersedikit';
      case SortBy.hargaJualTinggi:
        return 'Harga Tertinggi';
      case SortBy.hargaJualRendah:
        return 'Harga Terendah';
      case SortBy.marginTinggi:
        return 'Margin Tertinggi';
    }
  }
}

// ─────────────────────────────────────────────
// MAIN SCREEN
// ─────────────────────────────────────────────
class BarangScreen extends StatefulWidget {
  const BarangScreen({super.key});
  @override
  State<BarangScreen> createState() => _BarangScreenState();
}

class _BarangScreenState extends State<BarangScreen>
    with SingleTickerProviderStateMixin {
  final _searchCtrl = TextEditingController();
  String _query = '';
  ProductGroup? _filterGroup; // null = semua
  SortBy _sortBy = SortBy.name;
  bool _showGridView = true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Product> _applyFilters(List<Product> all) {
    var list = all.where((p) {
      final matchSearch =
          _query.isEmpty ||
          p.name.toLowerCase().contains(_query.toLowerCase()) ||
          (p.barcode?.contains(_query) ?? false);
      final matchGroup = _filterGroup == null || p.group == _filterGroup;
      return matchSearch && matchGroup;
    }).toList();

    switch (_sortBy) {
      case SortBy.name:
        list.sort((a, b) => a.name.compareTo(b.name));
      case SortBy.stokTinggi:
        list.sort((a, b) => b.stock.compareTo(a.stock));
      case SortBy.stokRendah:
        list.sort((a, b) => a.stock.compareTo(b.stock));
      case SortBy.hargaJualTinggi:
        list.sort((a, b) => b.sellPrice.compareTo(a.sellPrice));
      case SortBy.hargaJualRendah:
        list.sort((a, b) => a.sellPrice.compareTo(b.sellPrice));
      case SortBy.marginTinggi:
        list.sort((a, b) => b.marginPercent.compareTo(a.marginPercent));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProductProvider>(
      builder: (context, pp, _) {
        final filtered = _applyFilters(pp.products);
        final stats = pp.stats;

        if (pp.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return CustomScrollView(
          slivers: [
            // Header statistik ikut scroll
            SliverToBoxAdapter(child: _buildHeader(stats, pp.products.length)),
            // Filter grup ikut scroll
            SliverToBoxAdapter(child: _buildGroupFilter(pp.availableGroups)),
            // Toolbar ikut scroll
            SliverToBoxAdapter(child: _buildToolbar(filtered.length)),
            // Konten
            if (filtered.isEmpty)
              SliverFillRemaining(child: _buildEmpty())
            else if (_showGridView)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    childAspectRatio: 1.2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _ProductGridCard(
                      product: filtered[i],
                      onEdit: () =>
                          _showProductForm(context, product: filtered[i]),
                      onDelete: () => _confirmDelete(context, filtered[i]),
                    ),
                    childCount: filtered.length,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _ProductListRow(
                        product: filtered[i],
                        onEdit: () =>
                            _showProductForm(context, product: filtered[i]),
                        onDelete: () => _confirmDelete(context, filtered[i]),
                      ),
                    ),
                    childCount: filtered.length,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  // ── Header statistik ──
  Widget _buildHeader(Map<String, dynamic> stats, int total) {
    final totalModal = (stats['total_modal'] as int?) ?? 0;
    final totalNilai = (stats['total_nilai'] as int?) ?? 0;
    final lowStock = (stats['low_stock'] as int?) ?? 0;
    final outStock = (stats['out_of_stock'] as int?) ?? 0;
    final profit = totalNilai - totalModal;

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _statBadge('Total SKU', '$total', Icons.inventory_2_outlined),
              const SizedBox(width: 8),
              _statBadge(
                'Stok Menipis',
                '$lowStock',
                Icons.warning_amber_outlined,
                color: Colors.amber,
              ),
              const SizedBox(width: 8),
              _statBadge(
                'Habis',
                '$outStock',
                Icons.remove_shopping_cart_outlined,
                color: Colors.red.shade300,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _valueStat('Modal', totalModal, Colors.white70),
                ),
                Container(width: 1, height: 32, color: Colors.white24),
                Expanded(
                  child: _valueStat('Nilai Jual', totalNilai, Colors.white),
                ),
                Container(width: 1, height: 32, color: Colors.white24),
                Expanded(
                  child: _valueStat(
                    'Est. Untung',
                    profit,
                    const Color(0xFF86EFAC),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBadge(String label, String value, IconData icon, {Color? color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color ?? Colors.white70),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color ?? Colors.white,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(fontSize: 9, color: Colors.white60),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _valueStat(String label, int value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.white60),
        ),
        const SizedBox(height: 2),
        Text(
          'Rp ${formatRupiah(value)}',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: color,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  // ── Filter grup horizontal scroll ──
  Widget _buildGroupFilter(List<ProductGroup> groups) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          _groupChip(null, '🔍 Semua'),
          ...groups.map((g) => _groupChip(g, '${g.emoji} ${g.label}')),
        ],
      ),
    );
  }

  Widget _groupChip(ProductGroup? group, String label) {
    final isActive = _filterGroup == group;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _filterGroup = group),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF1D4ED8) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive ? const Color(0xFF1D4ED8) : Colors.grey.shade200,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: const Color(0xFF1D4ED8).withValues(alpha: 0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isActive ? Colors.white : Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }

  // ── Toolbar: search + sort + view toggle + tambah ──
  Widget _buildToolbar(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari nama / barcode...',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                prefixIcon: Icon(
                  Icons.search,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF1D4ED8)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Sort
          _toolBtn(Icons.sort, tooltip: _sortBy.label, onTap: _showSortSheet),
          const SizedBox(width: 6),
          // Grid/List toggle
          _toolBtn(
            _showGridView ? Icons.view_list : Icons.grid_view,
            onTap: () => setState(() => _showGridView = !_showGridView),
          ),
          const SizedBox(width: 6),
          // Tambah
          ElevatedButton.icon(
            onPressed: () => _showProductForm(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Tambah'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolBtn(IconData icon, {VoidCallback? onTap, String? tooltip}) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Icon(icon, size: 18, color: Colors.grey.shade700),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('🔍', style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(
            'Tidak ada barang ditemukan',
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () {
              _searchCtrl.clear();
              setState(() {
                _query = '';
                _filterGroup = null;
              });
            },
            child: const Text('Reset filter'),
          ),
        ],
      ),
    );
  }

  void _showSortSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Urutkan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...SortBy.values.map(
              (s) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Radio<SortBy>(
                  value: s,
                  groupValue: _sortBy,
                  activeColor: const Color(0xFF7C3AED),
                  onChanged: (v) {
                    setState(() => _sortBy = v!);
                    Navigator.pop(ctx);
                  },
                ),
                title: Text(s.label, style: const TextStyle(fontSize: 13)),
              ),
            ),
            SizedBox(height: MediaQuery.of(ctx).padding.bottom),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Text('🗑️ '),
            Text(
              'Hapus ${product.name}?',
              style: const TextStyle(fontSize: 15),
            ),
          ],
        ),
        content: const Text('Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<ProductProvider>().removeProduct(product.id);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showProductForm(BuildContext context, {Product? product}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ProductFormSheet(product: product),
    );
  }
}

// ─────────────────────────────────────────────
// GRID CARD
// ─────────────────────────────────────────────
class _ProductGridCard extends StatelessWidget {
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _ProductGridCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  Color get _stockColor {
    if (product.isOutOfStock) return const Color(0xFFEF4444);
    if (product.isLowStock) return const Color(0xFFF59E0B);
    return const Color(0xFF22C55E);
  }

  @override
  Widget build(BuildContext context) {
    final margin = product.marginPercent;
    final isGoodMargin = margin >= 15;

    return GestureDetector(
      onLongPress: () => _showQuickActions(context),
      onTap: onEdit,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: product.isOutOfStock
                ? const Color(0xFFFCA5A5)
                : product.isLowStock
                ? const Color(0xFFFDE68A)
                : Colors.grey.shade200,
            width: product.isOutOfStock || product.isLowStock ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Emoji + badge stok ──
            Stack(
              children: [
                Container(
                  width: double.infinity,
                  height: 150,
                  decoration: BoxDecoration(
                    color: _stockColor.withValues(alpha: 0.08),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(13),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      product.emoji,
                      style: const TextStyle(fontSize: 36),
                    ),
                  ),
                ),
                // Badge unit
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1D4ED8),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      product.unit.label,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                // Badge margin
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isGoodMargin
                          ? const Color(0xFF22C55E)
                          : Colors.orange,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${margin.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        fontSize: 9,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // ── Info produk ──
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F2937),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),

                    // Harga beli (modal)
                    Row(
                      children: [
                        const Text(
                          'Beli ',
                          style: TextStyle(
                            fontSize: 9,
                            color: Color(0xFF9CA3AF),
                          ),
                        ),
                        Text(
                          'Rp ${formatRupiah(product.buyPrice)}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF6B7280),
                            decoration: TextDecoration.lineThrough,
                            decorationColor: Color(0xFF9CA3AF),
                          ),
                        ),
                      ],
                    ),

                    // Harga jual
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Rp ${formatRupiah(product.sellPrice)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: _stockColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${product.stock}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: _stockColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Stok indicator
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuickActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              product.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              '${product.group.label} • ${product.unit.label}',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
            const Divider(height: 24),

            // Detail harga
            _detailRow(
              'Harga Beli',
              'Rp ${formatRupiah(product.buyPrice)}',
              Colors.grey.shade700,
            ),
            _detailRow(
              'Harga Jual',
              'Rp ${formatRupiah(product.sellPrice)}',
              const Color(0xFF1D4ED8),
            ),
            _detailRow(
              'Keuntungan',
              'Rp ${formatRupiah(product.profit)} (${product.marginPercent.toStringAsFixed(1)}%)',
              product.marginPercent >= 15
                  ? const Color(0xFF22C55E)
                  : Colors.orange,
            ),
            _detailRow(
              'Stok',
              '${product.stock} ${product.unit.label} (min: ${product.minStock})',
              product.isLowStock ? Colors.red : const Color(0xFF374151),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onEdit();
                    },
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF7C3AED),
                      side: const BorderSide(color: Color(0xFF7C3AED)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onDelete();
                    },
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Hapus'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: MediaQuery.of(ctx).padding.bottom),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, Color valueColor) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────
// LIST ROW
// ─────────────────────────────────────────────
class _ProductListRow extends StatelessWidget {
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _ProductListRow({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final margin = product.marginPercent;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: product.isOutOfStock
              ? const Color(0xFFFCA5A5)
              : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          // Emoji
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(product.emoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1D4ED8),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        product.unit.label,
                        style: const TextStyle(
                          fontSize: 9,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        product.group.label,
                        style: TextStyle(
                          fontSize: 9,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1F2937),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      'Beli: Rp ${formatRupiah(product.buyPrice)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const Text(
                      '  →  ',
                      style: TextStyle(fontSize: 10, color: Color(0xFF9CA3AF)),
                    ),
                    Text(
                      'Jual: Rp ${formatRupiah(product.sellPrice)}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: margin >= 15
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '+${margin.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: margin >= 15
                              ? const Color(0xFF059669)
                              : Colors.orange.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: product.isOutOfStock
                      ? const Color(0xFFFEF2F2)
                      : product.isLowStock
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${product.stock}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: product.isOutOfStock
                        ? const Color(0xFFDC2626)
                        : product.isLowStock
                        ? Colors.orange.shade700
                        : const Color(0xFF059669),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  GestureDetector(
                    onTap: onEdit,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FE),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.edit_outlined,
                        size: 14,
                        color: Color(0xFF7C3AED),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: onDelete,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.delete_outline,
                        size: 14,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// FORM TAMBAH / EDIT
// ─────────────────────────────────────────────
class _ProductFormSheet extends StatefulWidget {
  final Product? product;
  const _ProductFormSheet({this.product});
  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl,
      _buyCtrl,
      _sellCtrl,
      _stockCtrl,
      _minStockCtrl,
      _barcodeCtrl,
      _descCtrl;
  String _emoji = '📦';
  ProductUnit _unit = ProductUnit.pcs;
  ProductGroup _group = ProductGroup.makanan;

  bool get isEditing => widget.product != null;

  // Auto-hitung harga jual saat harga beli berubah (dengan margin default 20%)
  double _marginTarget = 20;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _buyCtrl = TextEditingController(
      text: p != null ? p.buyPrice.toString() : '',
    );
    _sellCtrl = TextEditingController(
      text: p != null ? p.sellPrice.toString() : '',
    );
    _stockCtrl = TextEditingController(
      text: p != null ? p.stock.toString() : '',
    );
    _minStockCtrl = TextEditingController(
      text: p != null ? p.minStock.toString() : '10',
    );
    _barcodeCtrl = TextEditingController(text: p?.barcode ?? '');
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _emoji = p?.emoji ?? '📦';
    _unit = p?.unit ?? ProductUnit.pcs;
    _group = p?.group ?? ProductGroup.makanan;

    if (p != null && p.buyPrice > 0) {
      _marginTarget = p.marginPercent;
    }

    _buyCtrl.addListener(_autoCalcSell);
  }

  void _autoCalcSell() {
    final buy = int.tryParse(_buyCtrl.text) ?? 0;
    if (buy > 0 && _sellCtrl.text.isEmpty) {
      final sell = (buy * (1 + _marginTarget / 100)).round();
      _sellCtrl.text = sell.toString();
    }
  }

  @override
  void dispose() {
    _buyCtrl.removeListener(_autoCalcSell);
    for (final c in [
      _nameCtrl,
      _buyCtrl,
      _sellCtrl,
      _stockCtrl,
      _minStockCtrl,
      _barcodeCtrl,
      _descCtrl,
    ])
      c.dispose();
    super.dispose();
  }

  int get _previewProfit {
    final buy = int.tryParse(_buyCtrl.text) ?? 0;
    final sell = int.tryParse(_sellCtrl.text) ?? 0;
    return sell - buy;
  }

  double get _previewMargin {
    final buy = int.tryParse(_buyCtrl.text) ?? 0;
    final sell = int.tryParse(_sellCtrl.text) ?? 0;
    if (buy <= 0) return 0;
    return ((sell - buy) / buy) * 100;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final pp = context.read<ProductProvider>();
    final buy = int.parse(_buyCtrl.text);
    final sell = int.parse(_sellCtrl.text);
    final stock = int.parse(_stockCtrl.text);
    final minStock = int.tryParse(_minStockCtrl.text) ?? 10;

    final product = Product(
      id: widget.product?.id ?? '',
      name: _nameCtrl.text.trim(),
      buyPrice: buy,
      sellPrice: sell,
      stock: stock,
      minStock: minStock,
      emoji: _emoji,
      unit: _unit,
      group: _group,
      barcode: _barcodeCtrl.text.trim().isEmpty
          ? null
          : _barcodeCtrl.text.trim(),
      description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
    );

    if (isEditing) {
      await pp.editProduct(product);
    } else {
      await pp.addProduct(product);
    }

    if (mounted) Navigator.pop(context);
  }

  static const _emojis = [
    '📦',
    '🌾',
    '🍚',
    '🍬',
    '🧂',
    '🫙',
    '🛢️',
    '🍜',
    '🍪',
    '🐟',
    '🍶',
    '💧',
    '🧋',
    '🥛',
    '🍟',
    '🍿',
    '🧴',
    '🧺',
    '🍋',
    '🧹',
    '🧻',
    '🧼',
    '💊',
    '🩺',
    '🚬',
    '🍯',
    '🌽',
    '🥚',
    '☕',
    '🫗',
    '🥐',
    '🍅',
    '🧊',
    '💄',
    '🪣',
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            shrinkWrap: true,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Title ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEditing ? 'Edit Barang' : 'Tambah Barang Baru',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  // Preview profit real-time
                  ValueListenableBuilder(
                    valueListenable: _sellCtrl,
                    builder: (_, _, _) => ValueListenableBuilder(
                      valueListenable: _buyCtrl,
                      builder: (_, _, _) {
                        final profit = _previewProfit;
                        final margin = _previewMargin;
                        if (profit <= 0) return const SizedBox();
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: margin >= 15
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '+Rp ${formatRupiah(profit)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: margin >= 15
                                      ? const Color(0xFF059669)
                                      : Colors.orange.shade700,
                                ),
                              ),
                              Text(
                                '${margin.toStringAsFixed(1)}% margin',
                                style: TextStyle(
                                  fontSize: 9,
                                  color: margin >= 15
                                      ? const Color(0xFF059669)
                                      : Colors.orange.shade700,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Emoji picker ──
              const Text(
                'Icon',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _emojis.length,
                  itemBuilder: (ctx, i) {
                    final e = _emojis[i];
                    final isSelected = _emoji == e;
                    return GestureDetector(
                      onTap: () => setState(() => _emoji = e),
                      child: Container(
                        width: 42,
                        height: 42,
                        margin: const EdgeInsets.only(right: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFEDE9FE)
                              : const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF7C3AED)
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Text(e, style: const TextStyle(fontSize: 20)),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // ── Nama ──
              _label('Nama Barang'),
              _field(
                _nameCtrl,
                hint: 'Contoh: Indomie Goreng',
                validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 12),

              // ── Grup & Unit ──
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Grup'),
                        DropdownButtonFormField<ProductGroup>(
                          initialValue: _group,
                          onChanged: (v) => setState(() => _group = v!),
                          decoration: _dropDecoration(),
                          isExpanded: true,
                          items: ProductGroup.values
                              .map(
                                (g) => DropdownMenuItem(
                                  value: g,
                                  child: Text(
                                    '${g.emoji} ${g.label}',
                                    style: const TextStyle(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Satuan'),
                        DropdownButtonFormField<ProductUnit>(
                          initialValue: _unit,
                          onChanged: (v) => setState(() => _unit = v!),
                          decoration: _dropDecoration(),
                          items: ProductUnit.values
                              .map(
                                (u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(
                                    u.label,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Harga beli & jual ──
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Harga Beli (Modal)'),
                        _field(
                          _buyCtrl,
                          hint: '0',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Harga Jual'),
                        _field(
                          _sellCtrl,
                          hint: '0',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: (v) {
                            if (v!.isEmpty) return 'Wajib diisi';
                            final buy = int.tryParse(_buyCtrl.text) ?? 0;
                            final sell = int.tryParse(v) ?? 0;
                            if (sell < buy) return 'Lebih kecil dari modal!';
                            return null;
                          },
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Stok & min stok ──
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Stok Saat Ini'),
                        _field(
                          _stockCtrl,
                          hint: '0',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Stok Minimum (Alert)'),
                        _field(
                          _minStockCtrl,
                          hint: '10',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Barcode (opsional) ──
              _label('Barcode (Opsional)'),
              _field(_barcodeCtrl, hint: 'Scan atau ketik barcode'),
              const SizedBox(height: 12),

              // ── Deskripsi (opsional) ──
              _label('Keterangan (Opsional)'),
              _field(_descCtrl, hint: 'Catatan tambahan...', maxLines: 2),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    isEditing ? 'Simpan Perubahan' : 'Tambah Barang',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Color(0xFF374151),
      ),
    ),
  );

  Widget _field(
    TextEditingController ctrl, {
    String? hint,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    int maxLines = 1,
    void Function(String)? onChanged,
  }) => TextFormField(
    controller: ctrl,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    validator: validator,
    maxLines: maxLines,
    onChanged: onChanged,
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF7C3AED)),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.red),
      ),
    ),
  );

  InputDecoration _dropDecoration() => InputDecoration(
    filled: true,
    fillColor: const Color(0xFFF9FAFB),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Colors.grey.shade200),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Colors.grey.shade200),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFF7C3AED)),
    ),
  );
}
