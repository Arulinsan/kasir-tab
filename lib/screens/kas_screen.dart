// lib/screens/kas_screen.dart
// =====================================================
// LAYAR KAS
// =====================================================
// Mencatat kas masuk/keluar di luar transaksi penjualan,
// misalnya setor modal, bayar listrik, dsb. Disimpan ke
// tabel cash_flows di SQLite.
// =====================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/cash_flow.dart';
import '../providers/cash_flow_provider.dart';
import '../utils/formatters.dart';

class KasScreen extends StatefulWidget {
  const KasScreen({super.key});

  @override
  State<KasScreen> createState() => _KasScreenState();
}

class _KasScreenState extends State<KasScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CashFlowProvider>().loadCashFlows();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: Consumer<CashFlowProvider>(
        builder: (context, kasProvider, _) {
          if (kasProvider.isLoading && kasProvider.cashFlows.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          return Column(
            children: [
              _buildBalanceCard(kasProvider.balance),
              Expanded(
                child: kasProvider.cashFlows.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.account_balance_wallet_outlined,
                                size: 56, color: Colors.grey.shade300),
                            const SizedBox(height: 12),
                            Text('Belum ada catatan kas',
                                style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 14)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: kasProvider.cashFlows.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 10),
                        itemBuilder: (ctx, i) {
                          final cf = kasProvider.cashFlows[i];
                          return _CashFlowRow(
                            cashFlow: cf,
                            onDelete: () => kasProvider.removeCashFlow(cf.id),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddCashFlowSheet(context),
        backgroundColor: const Color(0xFF7C3AED),
        icon: const Icon(Icons.add),
        label: const Text('Catat Kas'),
      ),
    );
  }

  Widget _buildBalanceCard(int balance) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF059669), Color(0xFF10B981)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Saldo Kas (Non-Penjualan)',
              style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 6),
          Text('Rp ${formatRupiah(balance)}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _showAddCashFlowSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _CashFlowFormSheet(),
    );
  }
}

class _CashFlowRow extends StatelessWidget {
  final CashFlow cashFlow;
  final VoidCallback onDelete;

  const _CashFlowRow({required this.cashFlow, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final isMasuk = cashFlow.type == CashFlowType.masuk;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isMasuk
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isMasuk ? Icons.arrow_downward : Icons.arrow_upward,
              size: 18,
              color: isMasuk
                  ? const Color(0xFF059669)
                  : const Color(0xFFDC2626),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cashFlow.description,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F2937))),
                const SizedBox(height: 2),
                Text(formatDateTime(cashFlow.createdAt),
                    style:
                        TextStyle(fontSize: 11.5, color: Colors.grey.shade500)),
              ],
            ),
          ),
          Text(
            '${isMasuk ? '+' : '-'}Rp ${formatRupiah(cashFlow.amount)}',
            style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: isMasuk
                    ? const Color(0xFF059669)
                    : const Color(0xFFDC2626)),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.close, size: 16),
            color: Colors.grey.shade400,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _CashFlowFormSheet extends StatefulWidget {
  const _CashFlowFormSheet();

  @override
  State<_CashFlowFormSheet> createState() => _CashFlowFormSheetState();
}

class _CashFlowFormSheetState extends State<_CashFlowFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  CashFlowType _type = CashFlowType.masuk;

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    await context.read<CashFlowProvider>().addCashFlow(
          type: _type,
          description: _descCtrl.text.trim(),
          amount: int.parse(_amountCtrl.text),
        );

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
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
              const Text('Catat Kas',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2937))),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _typeChip(CashFlowType.masuk, 'Kas Masuk',
                        Icons.arrow_downward, const Color(0xFF059669)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _typeChip(CashFlowType.keluar, 'Kas Keluar',
                        Icons.arrow_upward, const Color(0xFFDC2626)),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              const Text('Keterangan',
                  style:
                      TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descCtrl,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                decoration: _inputDecoration('Contoh: Setor modal awal'),
              ),
              const SizedBox(height: 12),

              const Text('Jumlah (Rp)',
                  style:
                      TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Wajib diisi';
                  if (int.tryParse(v) == null) return 'Angka tidak valid';
                  return null;
                },
                decoration: _inputDecoration('0'),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Simpan',
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeChip(
      CashFlowType type, String label, IconData icon, Color color) {
    final isSelected = _type == type;
    return GestureDetector(
      onTap: () => setState(() => _type = type),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: isSelected ? color : Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: isSelected ? color : Colors.grey.shade500),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? color : Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF7C3AED)),
      ),
    );
  }
}
