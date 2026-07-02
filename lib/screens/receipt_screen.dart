// lib/screens/receipt_screen.dart
// Struk pembayaran + cetak ke printer thermal via flutter_thermal_printer

import 'package:flutter/material.dart';
import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import '../models/transaction.dart';
import '../utils/formatters.dart';
import 'main_shell.dart';

class ReceiptScreen extends StatefulWidget {
  final TransactionModel transaction;
  final bool fromHistory;

  const ReceiptScreen({
    super.key,
    required this.transaction,
    this.fromHistory = false,
  });

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  final _printer = FlutterThermalPrinter.instance;

  bool _isPrinting = false;
  bool _isScanning = false;
  List<Printer> _devices = [];
  Printer? _connectedPrinter;

  Future<void> _scanDevices() async {
    setState(() {
      _isScanning = true;
      _devices = [];
    });
    try {
      // Scan Bluetooth selama 3 detik
      await _printer.getPrinters(
        refreshDuration: const Duration(seconds: 3),
        connectionTypes: [ConnectionType.BLE, ConnectionType.BLE],
      );
      // getPrinters menggunakan stream — ambil snapshot setelah scan selesai
      await Future.delayed(const Duration(seconds: 3));
    } catch (e) {
      _showSnack('Gagal scan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _connectAndPrint(Printer device) async {
    Navigator.pop(context); // tutup bottom sheet dulu
    setState(() => _isPrinting = true);
    try {
      await _printer.connect(device);
      setState(() => _connectedPrinter = device);
      await _doPrint(device);
    } catch (e) {
      _showSnack('Gagal terhubung: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  Future<void> _doPrint(Printer device) async {
    setState(() => _isPrinting = true);
    try {
      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm58, profile);
      List<int> bytes = [];

      final trx = widget.transaction;

      // Header toko
      bytes += generator.text(
        'TOKO SEMBAKO BAROKAH',
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size1,
          width: PosTextSize.size1,
        ),
      );
      bytes += generator.text(
        'Jl. Mawar No. 12, Jakarta',
        styles: const PosStyles(align: PosAlign.center),
      );
      bytes += generator.hr();

      // Info transaksi
      bytes += generator.text('No : ${trx.invoiceNo}');
      bytes += generator.text('Tgl: ${formatDateTime(trx.createdAt)}');
      bytes += generator.text('Kas: ${trx.cashier}');
      bytes += generator.hr();

      // Item-item
      for (final item in trx.items) {
        // Nama produk (maks 32 karakter)
        final name = item.productName.length > 32
            ? '${item.productName.substring(0, 29)}...'
            : item.productName;
        bytes += generator.text(name);
        bytes += generator.row([
          PosColumn(
            text: '  ${item.quantity}x${formatRupiah(item.price)}',
            width: 8,
          ),
          PosColumn(
            text: formatRupiah(item.total),
            width: 4,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);
      }

      bytes += generator.hr();
      bytes += generator.row([
        PosColumn(text: 'Sub Total', width: 7),
        PosColumn(
          text: 'Rp ${formatRupiah(trx.subTotal)}',
          width: 5,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
      bytes += generator.row([
        PosColumn(
          text: 'Diskon(${(trx.discountPercent * 100).toStringAsFixed(0)}%)',
          width: 7,
        ),
        PosColumn(
          text: '-Rp ${formatRupiah(trx.discountAmount)}',
          width: 5,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
      bytes += generator.row([
        PosColumn(
          text: 'Pajak(${(trx.taxPercent * 100).toStringAsFixed(0)}%)',
          width: 7,
        ),
        PosColumn(
          text: '+Rp ${formatRupiah(trx.taxAmount)}',
          width: 5,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
      bytes += generator.hr();
      bytes += generator.row([
        PosColumn(text: 'TOTAL', width: 6, styles: const PosStyles(bold: true)),
        PosColumn(
          text: 'Rp ${formatRupiah(trx.grandTotal)}',
          width: 6,
          styles: const PosStyles(bold: true, align: PosAlign.right),
        ),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Bayar(${trx.payMethod.label})', width: 6),
        PosColumn(
          text: 'Rp ${formatRupiah(trx.amountPaid)}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Kembali', width: 6),
        PosColumn(
          text: 'Rp ${formatRupiah(trx.changeAmount)}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
      bytes += generator.hr();
      bytes += generator.text(
        'Terima kasih!',
        styles: const PosStyles(align: PosAlign.center),
      );
      bytes += generator.text(
        'Selamat berbelanja kembali',
        styles: const PosStyles(align: PosAlign.center),
      );
      bytes += generator.feed(3);
      bytes += generator.cut();

      await _printer.printData(device, bytes);
      _showSnack('Struk berhasil dicetak!');
    } catch (e) {
      _showSnack('Gagal cetak: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : const Color(0xFF059669),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showPrinterDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pilih Printer Bluetooth',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  TextButton.icon(
                    onPressed: _isScanning
                        ? null
                        : () async {
                            setSheetState(() => _isScanning = true);
                            await _scanDevices();
                            setSheetState(() => _isScanning = false);
                          },
                    icon: _isScanning
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh, size: 16),
                    label: Text(_isScanning ? 'Scanning...' : 'Scan'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              StreamBuilder<List<Printer>>(
                stream: _printer.devicesStream,
                builder: (ctx, snap) {
                  final devices = snap.data ?? [];
                  if (devices.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.bluetooth_disabled,
                              size: 40,
                              color: Colors.grey.shade300,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _isScanning
                                  ? 'Sedang mencari printer...'
                                  : 'Tekan Scan untuk cari printer.\nPastikan Bluetooth aktif.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: devices.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: Colors.grey.shade100),
                    itemBuilder: (ctx2, i) {
                      final dev = devices[i];
                      final isConnected =
                          dev.address == _connectedPrinter?.address;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isConnected
                                ? const Color(0xFFEDE9FE)
                                : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.print,
                            color: isConnected
                                ? const Color(0xFF7C3AED)
                                : Colors.grey.shade500,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          dev.name ?? 'Printer Tidak Dikenal',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          dev.address ?? '',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        trailing: isConnected
                            ? const Icon(
                                Icons.check_circle,
                                color: Color(0xFF7C3AED),
                                size: 20,
                              )
                            : null,
                        onTap: () => _connectAndPrint(dev),
                      );
                    },
                  );
                },
              ),
              SizedBox(height: MediaQuery.of(ctx).padding.bottom + 8),
            ],
          ),
        ),
      ),
    );
    // Auto-scan saat dialog dibuka
    _scanDevices();
  }

  @override
  Widget build(BuildContext context) {
    final trx = widget.transaction;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF1F2937),
        automaticallyImplyLeading: widget.fromHistory,
        title: const Text(
          'Struk Pembayaran',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        actions: [
          IconButton(
            icon: _isPrinting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.print_outlined),
            tooltip: 'Cetak struk',
            onPressed: _isPrinting ? null : _showPrinterDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              children: [
                // ── Kartu struk ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          color: Color(0xFFECFDF5),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Color(0xFF22C55E),
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Pembayaran Berhasil',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'TOKO SEMBAKO BAROKAH',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Jl. Mawar No. 12, Jakarta',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _dashedDivider(),
                      const SizedBox(height: 10),
                      _infoRow('No. Invoice', trx.invoiceNo),
                      _infoRow('Tanggal', formatDateTime(trx.createdAt)),
                      _infoRow('Kasir', trx.cashier),
                      const SizedBox(height: 10),
                      _dashedDivider(),
                      const SizedBox(height: 10),
                      ...trx.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.productName,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF374151),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${item.quantity} x Rp ${formatRupiah(item.price)}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                'Rp ${formatRupiah(item.total)}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1F2937),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      _dashedDivider(),
                      const SizedBox(height: 10),
                      _summaryLine('Sub Total', trx.subTotal),
                      _summaryLine(
                        'Diskon (${(trx.discountPercent * 100).toStringAsFixed(0)}%)',
                        -trx.discountAmount,
                      ),
                      _summaryLine(
                        'Pajak (${(trx.taxPercent * 100).toStringAsFixed(0)}%)',
                        trx.taxAmount,
                      ),
                      const SizedBox(height: 8),
                      _dashedDivider(),
                      const SizedBox(height: 8),
                      _summaryLine(
                        'TOTAL',
                        trx.grandTotal,
                        isBold: true,
                        color: const Color(0xFF7C3AED),
                      ),
                      const SizedBox(height: 6),
                      _summaryLine(
                        'Bayar (${trx.payMethod.label})',
                        trx.amountPaid,
                      ),
                      _summaryLine('Kembali', trx.changeAmount),
                      const SizedBox(height: 16),
                      _dashedDivider(),
                      const SizedBox(height: 12),
                      Text(
                        'Terima kasih telah berbelanja!',
                        style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Info printer terhubung
                if (_connectedPrinter != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.bluetooth_connected,
                          color: Color(0xFF059669),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Terhubung: ${_connectedPrinter!.name ?? _connectedPrinter!.address}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF059669),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _isPrinting
                              ? null
                              : () => _doPrint(_connectedPrinter!),
                          child: const Text(
                            'Cetak Ulang',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),

      // ── Bottom bar ──
      bottomNavigationBar: Container(
        color: Colors.white,
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPad + 12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isPrinting ? null : _showPrinterDialog,
                icon: _isPrinting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.print_outlined, size: 18),
                label: Text(_isPrinting ? 'Mencetak...' : 'Cetak Struk'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: Color(0xFF7C3AED)),
                  foregroundColor: const Color(0xFF7C3AED),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  if (widget.fromHistory) {
                    Navigator.of(context).pop();
                  } else {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const MainShell()),
                      (route) => false,
                    );
                  }
                },
                icon: const Icon(Icons.point_of_sale_outlined, size: 18),
                label: const Text('Transaksi Baru'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C3AED),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dashedDivider() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 6).floor();
        return Row(
          children: List.generate(
            count,
            (_) => Expanded(
              child: Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                color: Colors.grey.shade300,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF374151),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryLine(
    String label,
    int value, {
    bool isBold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: isBold ? 13.5 : 12.5,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: color ?? const Color(0xFF374151),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Rp ${formatRupiah(value)}',
            style: TextStyle(
              fontSize: isBold ? 13.5 : 12.5,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: color ?? const Color(0xFF1F2937),
            ),
          ),
        ],
      ),
    );
  }
}
