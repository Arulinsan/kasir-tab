// lib/models/cash_flow.dart
// Model untuk catatan kas masuk/keluar di luar transaksi penjualan
// (contoh: setor modal, bayar listrik, ambil uang pribadi, dll)

enum CashFlowType { masuk, keluar }

extension CashFlowTypeLabel on CashFlowType {
  String get label => this == CashFlowType.masuk ? 'Kas Masuk' : 'Kas Keluar';

  static CashFlowType fromString(String value) {
    return value == 'Kas Masuk' ? CashFlowType.masuk : CashFlowType.keluar;
  }
}

class CashFlow {
  final String id;
  final CashFlowType type;
  final String description;
  final int amount;
  final DateTime createdAt;

  const CashFlow({
    required this.id,
    required this.type,
    required this.description,
    required this.amount,
    required this.createdAt,
  });

  factory CashFlow.fromMap(Map<String, dynamic> map) {
    return CashFlow(
      id: map['id'] as String,
      type: CashFlowTypeLabel.fromString(map['type'] as String),
      description: map['description'] as String,
      amount: map['amount'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.label,
      'description': description,
      'amount': amount,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
