// lib/screens/rekap_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/transaction_provider.dart';
import '../providers/cash_flow_provider.dart';
import '../providers/product_provider.dart';
import '../utils/formatters.dart';

class RekapScreen extends StatefulWidget {
  const RekapScreen({super.key});
  @override State<RekapScreen> createState() => _RekapScreenState();
}

class _RekapScreenState extends State<RekapScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TransactionProvider>().loadTransactions();
      context.read<CashFlowProvider>().loadCashFlows();
      context.read<ProductProvider>().loadProducts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: Consumer3<TransactionProvider, CashFlowProvider, ProductProvider>(
        builder: (context, trxProvider, kasProvider, productProvider, _) {
          final products = productProvider.products;
          final stats = productProvider.stats;

          // Stok menipis & habis
          final lowStock = products.where((p) => p.isLowStock && !p.isOutOfStock).toList();
          final outStock = products.where((p) => p.isOutOfStock).toList();

          // Produk terlaris
          final Map<String, int> soldCount = {};
          final Map<String, String> productNames = {};
          final Map<String, String> productEmoji = {};
          for (final trx in trxProvider.transactions) {
            for (final item in trx.items) {
              soldCount[item.productId] = (soldCount[item.productId] ?? 0) + item.quantity;
              productNames[item.productId] = item.productName;
              productEmoji[item.productId] = products.firstWhere(
                (p) => p.id == item.productId, orElse: () => products.isNotEmpty ? products.first : Product(id: '', name: '', buyPrice: 0, sellPrice: 0, stock: 0)).emoji;
            }
          }
          final topProducts = soldCount.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

          // Omzet & modal dari produk terjual
          final totalModal = (stats['total_modal'] as int?) ?? 0;
          final totalNilai = (stats['total_nilai'] as int?) ?? 0;
          final estUntung = totalNilai - totalModal;

          return RefreshIndicator(
            onRefresh: () async {
              await trxProvider.loadTransactions();
              await kasProvider.loadCashFlows();
              await productProvider.loadProducts();
            },
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                // ── Kartu omzet utama ──
                _buildOmzetCard(trxProvider),
                const SizedBox(height: 12),

                // ── 4 stat cards ──
                GridView.count(
                  crossAxisCount: 2, shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10, mainAxisSpacing: 10,
                  childAspectRatio: 2.0,
                  children: [
                    _statCard('Saldo Kas', kasProvider.balance, Icons.account_balance_wallet_outlined, const Color(0xFF059669)),
                    _statCard('Total SKU', products.length, Icons.inventory_2_outlined, const Color(0xFF7C3AED), isMoney: false, suffix: ' produk'),
                    _statCard('Nilai Modal', totalModal, Icons.price_check, const Color(0xFF3B82F6)),
                    _statCard('Est. Untung Stok', estUntung, Icons.trending_up, const Color(0xFFD97706)),
                  ],
                ),
                const SizedBox(height: 16),

                // ── Peringatan stok ──
                if (outStock.isNotEmpty || lowStock.isNotEmpty) ...[
                  _sectionTitle('⚠️ Perhatian Stok'),
                  const SizedBox(height: 8),
                  if (outStock.isNotEmpty) _stockAlertBanner(
                    '${outStock.length} produk HABIS',
                    outStock.map((p) => '${p.emoji} ${p.name}').take(3).join(', ') + (outStock.length > 3 ? '...' : ''),
                    const Color(0xFFFEF2F2), const Color(0xFFDC2626),
                  ),
                  if (outStock.isNotEmpty && lowStock.isNotEmpty) const SizedBox(height: 8),
                  if (lowStock.isNotEmpty) _stockAlertBanner(
                    '${lowStock.length} produk stok menipis',
                    lowStock.map((p) => '${p.emoji} ${p.name} (${p.stock})').take(3).join(', ') + (lowStock.length > 3 ? '...' : ''),
                    const Color(0xFFFEF3C7), const Color(0xFFD97706),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Produk terlaris ──
                _sectionTitle('🏆 Produk Terlaris'),
                const SizedBox(height: 8),
                if (topProducts.isEmpty)
                  _emptyCard('Belum ada data penjualan')
                else
                  _buildTopProducts(topProducts.take(5).toList(), productNames, productEmoji),
                const SizedBox(height: 16),

                // ── Komposisi stok per grup ──
                _sectionTitle('📊 Stok per Grup'),
                const SizedBox(height: 8),
                _buildGroupStats(products),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOmzetCard(TransactionProvider trxProvider) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: const Color(0xFF1E3A8A).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Omzet Hari Ini', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Text('Rp ${formatRupiah(trxProvider.todayOmzet)}',
              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(children: [
            _omzetChip(Icons.receipt_long_outlined, '${trxProvider.todayTrxCount} Transaksi'),
            const SizedBox(width: 8),
            _omzetChip(Icons.calendar_today_outlined,
                'Total ${trxProvider.transactions.length} invoice'),
          ]),
        ],
      ),
    );
  }

  Widget _omzetChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: Colors.white70),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
    ]),
  );

  Widget _statCard(String label, dynamic value, IconData icon, Color color, {bool isMoney = true, String suffix = ''}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Container(width: 36, height: 36, alignment: Alignment.center,
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 18, color: color)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
            const SizedBox(height: 2),
            Text(
              isMoney ? 'Rp ${formatRupiah(value as int)}' : '${value}$suffix',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
              overflow: TextOverflow.ellipsis,
            ),
          ])),
        ],
      ),
    );
  }

  Widget _stockAlertBanner(String title, String subtitle, Color bg, Color textColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        Icon(Icons.warning_amber_rounded, color: textColor, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(fontSize: 11, color: textColor.withOpacity(0.8))),
        ])),
      ]),
    );
  }

  Widget _buildTopProducts(List<MapEntry<String, int>> top, Map<String, String> names, Map<String, String> emojis) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade100)),
      child: Column(
        children: top.asMap().entries.map((e) {
          final rank = e.key + 1;
          final entry = e.value;
          final isLast = rank == top.length;
          final medals = ['🥇', '🥈', '🥉'];
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: isLast ? null : Border(bottom: BorderSide(color: Colors.grey.shade100)),
            ),
            child: Row(children: [
              Text(rank <= 3 ? medals[rank - 1] : '$rank', style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Text(emojis[entry.key] ?? '📦', style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(child: Text(names[entry.key] ?? '-',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF374151)), maxLines: 1, overflow: TextOverflow.ellipsis)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFFEDE9FE), borderRadius: BorderRadius.circular(8)),
                child: Text('${entry.value} terjual', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF7C3AED))),
              ),
            ]),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGroupStats(List<Product> products) {
    // Hitung total stok & nilai per grup
    final Map<ProductGroup, int> groupCount = {};
    final Map<ProductGroup, int> groupNilai = {};
    for (final p in products) {
      groupCount[p.group] = (groupCount[p.group] ?? 0) + 1;
      groupNilai[p.group] = (groupNilai[p.group] ?? 0) + (p.stock * p.sellPrice);
    }

    final sorted = groupCount.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxCount = sorted.isEmpty ? 1 : sorted.first.value;

    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade100)),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: sorted.map((e) {
          final group = e.key;
          final count = e.value;
          final nilai = groupNilai[group] ?? 0;
          final pct = count / maxCount;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Row(children: [
                  Text(group.emoji, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 6),
                  Text(group.label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('$count SKU', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                  Text('Rp ${formatRupiah(nilai)}', style: const TextStyle(fontSize: 10.5, color: Color(0xFF1D4ED8), fontWeight: FontWeight.w600)),
                ]),
              ]),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pct, minHeight: 5,
                  backgroundColor: Colors.grey.shade100,
                  valueColor: AlwaysStoppedAnimation(const Color(0xFF3B82F6).withOpacity(0.7 + pct * 0.3)),
                ),
              ),
            ]),
          );
        }).toList(),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)));

  Widget _emptyCard(String text) => Container(
    width: double.infinity, padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade100)),
    child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
  );
}
