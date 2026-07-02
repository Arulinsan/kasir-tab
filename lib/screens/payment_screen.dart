// lib/screens/payment_screen.dart
// =====================================================
// LAYAR PEMBAYARAN
// =====================================================
// Modal full-screen tempat kasir memilih metode bayar,
// memasukkan nominal uang diterima, dan melihat kembalian
// secara real-time sebelum transaksi disimpan ke database.
// =====================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';
import '../utils/formatters.dart';
import 'receipt_screen.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  PayMethod _method = PayMethod.tunai;
  String _amountInput = ''; // disimpan sebagai string digit mentah
  bool _isProcessing = false;

  int get _amountPaid => _amountInput.isEmpty ? 0 : int.parse(_amountInput);

  void _tapDigit(String digit) {
    setState(() {
      if (_amountInput.length >= 12) return; // batas wajar
      _amountInput += digit;
    });
  }

  void _backspace() {
    setState(() {
      if (_amountInput.isNotEmpty) {
        _amountInput = _amountInput.substring(0, _amountInput.length - 1);
      }
    });
  }

  void _clearAmount() {
    setState(() => _amountInput = '');
  }

  void _setExactAmount(int grandTotal) {
    setState(() => _amountInput = grandTotal.toString());
  }

  void _addQuickCash(int value) {
    setState(() {
      final current = _amountPaid;
      _amountInput = (current + value).toString();
    });
  }

  Future<void> _confirmPayment(CartProvider cart) async {
    final grandTotal = cart.grandTotal;

    // QRIS / Transfer dianggap pas (tidak ada kembalian uang fisik)
    final effectiveAmount =
        _method == PayMethod.tunai ? _amountPaid : grandTotal;

    if (_method == PayMethod.tunai && effectiveAmount < grandTotal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Uang diterima kurang dari total tagihan'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final soldQty = cart.soldQuantitiesSnapshot;
      final trx = await cart.processPayment(
        method: _method,
        amountPaid: effectiveAmount,
      );

      // Update stok di ProductProvider (memori) agar grid produk
      // langsung mencerminkan stok terbaru tanpa perlu reload DB
      if (mounted) {
        context.read<ProductProvider>().applyStockReduction(soldQty);
      }

      if (!mounted) return;

      // Ganti layar pembayaran dengan layar struk
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ReceiptScreen(transaction: trx)),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memproses pembayaran: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        final grandTotal = cart.grandTotal;
        final change =
            _method == PayMethod.tunai ? (_amountPaid - grandTotal) : 0;
        final canPay = _method != PayMethod.tunai || _amountPaid >= grandTotal;

        return Scaffold(
          backgroundColor: const Color(0xFFF3F4F6),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            foregroundColor: const Color(0xFF1F2937),
            title: const Text('Pembayaran',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          ),
          body: Row(
            children: [
              // ── Kiri: Ringkasan tagihan & metode ──
              Expanded(
                flex: 5,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTotalCard(grandTotal, cart.totalItemCount),
                      const SizedBox(height: 20),
                      const Text('Metode Pembayaran',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF374151))),
                      const SizedBox(height: 10),
                      _buildMethodSelector(),
                      const SizedBox(height: 20),
                      if (_method == PayMethod.tunai) ...[
                        const Text('Uang Diterima',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF374151))),
                        const SizedBox(height: 10),
                        _buildAmountDisplay(),
                        const SizedBox(height: 12),
                        _buildQuickCashRow(grandTotal),
                        const SizedBox(height: 16),
                        _buildChangeRow(change),
                      ] else ...[
                        _buildNonCashNotice(),
                      ],
                    ],
                  ),
                ),
              ),

              Container(width: 1, color: Colors.grey.shade200),

              // ── Kanan: Numpad ──
              if (_method == PayMethod.tunai)
                Expanded(
                  flex: 4,
                  child: _buildNumpad(),
                )
              else
                Expanded(
                  flex: 4,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Pastikan pembayaran ${_method.label} sudah dikonfirmasi sebelum melanjutkan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: (canPay && !_isProcessing)
                      ? () => _confirmPayment(cart)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF22C55E),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Selesaikan Pembayaran',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTotalCard(int grandTotal, int itemCount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF6D28D9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$itemCount item • Total Tagihan',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 6),
          Text('Rp ${formatRupiah(grandTotal)}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildMethodSelector() {
    return Row(
      children: PayMethod.values.map((m) {
        final isSelected = _method == m;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() {
                _method = m;
                _amountInput = '';
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF7C3AED)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF7C3AED)
                        : Colors.grey.shade300,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      m == PayMethod.tunai
                          ? Icons.payments_outlined
                          : m == PayMethod.qris
                              ? Icons.qr_code_scanner
                              : Icons.account_balance_outlined,
                      size: 20,
                      color: isSelected ? Colors.white : Colors.grey.shade600,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      m.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color:
                            isSelected ? Colors.white : Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAmountDisplay() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          const Text('Rp ',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF9CA3AF))),
          Expanded(
            child: Text(
              _amountInput.isEmpty ? '0' : formatRupiah(_amountPaid),
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937)),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickCashRow(int grandTotal) {
    final quickValues = [5000, 10000, 20000, 50000, 100000];
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _quickChip('Uang Pas', () => _setExactAmount(grandTotal),
              isPrimary: true),
          const SizedBox(width: 8),
          ...quickValues.map((v) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _quickChip('+${formatRupiah(v)}',
                    () => _addQuickCash(v)),
              )),
        ],
      ),
    );
  }

  Widget _quickChip(String label, VoidCallback onTap, {bool isPrimary = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isPrimary ? const Color(0xFFEDE9FE) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isPrimary ? const Color(0xFF7C3AED) : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isPrimary ? const Color(0xFF7C3AED) : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  Widget _buildChangeRow(int change) {
    final isEnough = change >= 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isEnough ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            isEnough ? 'Kembalian' : 'Kurang Bayar',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isEnough
                  ? const Color(0xFF059669)
                  : const Color(0xFFDC2626),
            ),
          ),
          Text(
            'Rp ${formatRupiah(change.abs())}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isEnough
                  ? const Color(0xFF059669)
                  : const Color(0xFFDC2626),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNonCashNotice() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFF3B82F6), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _method == PayMethod.qris
                  ? 'Minta pelanggan scan kode QRIS sejumlah total tagihan.'
                  : 'Pastikan dana transfer sudah diterima sebelum melanjutkan.',
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF1E40AF)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumpad() {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '000', '0', '⌫'];
    return Container(
      color: const Color(0xFFF9FAFB),
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 1.6,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: keys.length,
        itemBuilder: (ctx, i) {
          final key = keys[i];
          return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                if (key == '⌫') {
                  _backspace();
                } else {
                  _tapDigit(key);
                }
              },
              onLongPress: key == '⌫' ? _clearAmount : null,
              child: Center(
                child: key == '⌫'
                    ? const Icon(Icons.backspace_outlined,
                        size: 20, color: Color(0xFF374151))
                    : Text(
                        key,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1F2937)),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
