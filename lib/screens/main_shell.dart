// lib/screens/main_shell.dart
import 'package:flutter/material.dart';
import 'kasir_screen.dart';
import 'invoice_screen.dart';
import 'barang_screen.dart';
import 'kas_screen.dart';
import 'rekap_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  final _screens = const [
    KasirScreen(),
    InvoiceScreen(),
    BarangScreen(),
    KasScreen(),
    RekapScreen(),
  ];

  final _titles = const ['Kasir', 'Invoice', 'Barang', 'Kas', 'Rekap'];

  static const _tabs = [
    _TabItem(Icons.point_of_sale_outlined, Icons.point_of_sale, 'Kasir'),
    _TabItem(Icons.receipt_outlined, Icons.receipt, 'Invoice'),
    _TabItem(Icons.inventory_2_outlined, Icons.inventory_2, 'Barang'),
    _TabItem(
      Icons.account_balance_wallet_outlined,
      Icons.account_balance_wallet,
      'Kas',
    ),
    _TabItem(Icons.bar_chart_outlined, Icons.bar_chart, 'Rekap'),
  ];

  @override
  Widget build(BuildContext context) {
    final showAppBar = _selectedIndex != 0;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: showAppBar
          ? AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              foregroundColor: const Color(0xFF1F2937),
              title: Text(
                _titles[_selectedIndex],
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            )
          : null,
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: Container(
        // Tinggi dinamis: 56 konten + safe area bawah
        height: 56 + bottomPadding,
        decoration: BoxDecoration(
          color: const Color(0xFF1D4ED8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Padding(
          // Beri padding bawah untuk gesture bar / home indicator
          padding: EdgeInsets.only(bottom: bottomPadding),
          child: Row(
            children: List.generate(_tabs.length, (i) {
              final tab = _tabs[i];
              final isActive = _selectedIndex == i;
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _selectedIndex = i),
                  splashColor: Colors.white12,
                  highlightColor: Colors.white10,
                  child: SizedBox(
                    height: 56,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isActive ? tab.filledIcon : tab.outlineIcon,
                          size: 22,
                          color: isActive ? Colors.white : Colors.white60,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tab.label,
                          style: TextStyle(
                            fontSize: 10,
                            color: isActive ? Colors.white : Colors.white60,
                            fontWeight: isActive
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// Data class sederhana untuk tab
class _TabItem {
  final IconData outlineIcon;
  final IconData filledIcon;
  final String label;
  const _TabItem(this.outlineIcon, this.filledIcon, this.label);
}
