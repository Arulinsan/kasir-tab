// lib/main.dart
// =====================================================
// ENTRY POINT APLIKASI
// =====================================================
//
// Di sinilah semua Provider di-setup untuk seluruh aplikasi
// menggunakan MultiProvider. Setiap Provider mengelola satu
// bagian data yang sinkron dengan database SQLite:
//
//  - CartProvider        → keranjang & proses pembayaran
//  - ProductProvider      → daftar produk (tab Kasir & Barang)
//  - TransactionProvider  → riwayat transaksi (tab Invoice & Rekap)
//  - CashFlowProvider     → kas masuk/keluar (tab Kas & Rekap)
// =====================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/cart_provider.dart';
import 'providers/product_provider.dart';
import 'providers/transaction_provider.dart';
import 'providers/cash_flow_provider.dart';
import 'screens/main_shell.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => TransactionProvider()),
        ChangeNotifierProvider(create: (_) => CashFlowProvider()),
      ],
      child: MaterialApp(
        title: 'Kasir Toko Sembako',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7C3AED)),
          fontFamily: 'Roboto',
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF3F4F6),
        ),
        home: const MainShell(),
      ),
    );
  }
}
