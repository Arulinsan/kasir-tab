// lib/models/transaction.dart
// Model untuk data transaksi (header) & item transaksi

class TransactionItem {
  final String productId;
  final String productName;
  final int price;
  final int quantity;
  final int total;

  const TransactionItem({
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.total,
  });

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      productId: map['product_id'] as String,
      productName: map['product_name'] as String,
      price: map['price'] as int,
      quantity: map['quantity'] as int,
      total: map['total'] as int,
    );
  }

  Map<String, dynamic> toMap(String transactionId) {
    return {
      'transaction_id': transactionId,
      'product_id': productId,
      'product_name': productName,
      'price': price,
      'quantity': quantity,
      'total': total,
    };
  }
}

enum PayMethod { tunai, qris, transfer }

extension PayMethodLabel on PayMethod {
  String get label {
    switch (this) {
      case PayMethod.tunai:
        return 'Tunai';
      case PayMethod.qris:
        return 'QRIS';
      case PayMethod.transfer:
        return 'Transfer';
    }
  }

  static PayMethod fromString(String value) {
    return PayMethod.values.firstWhere(
      (e) => e.label == value,
      orElse: () => PayMethod.tunai,
    );
  }
}

class TransactionModel {
  final String id;
  final String invoiceNo;
  final String cashier;
  final int subTotal;
  final double discountPercent;
  final int discountAmount;
  final double taxPercent;
  final int taxAmount;
  final int adjustment;
  final int grandTotal;
  final PayMethod payMethod;
  final int amountPaid;
  final int changeAmount;
  final DateTime createdAt;
  final List<TransactionItem> items;

  const TransactionModel({
    required this.id,
    required this.invoiceNo,
    required this.cashier,
    required this.subTotal,
    required this.discountPercent,
    required this.discountAmount,
    required this.taxPercent,
    required this.taxAmount,
    required this.adjustment,
    required this.grandTotal,
    required this.payMethod,
    required this.amountPaid,
    required this.changeAmount,
    required this.createdAt,
    this.items = const [],
  });

  factory TransactionModel.fromMap(
    Map<String, dynamic> map, {
    List<TransactionItem> items = const [],
  }) {
    return TransactionModel(
      id: map['id'] as String,
      invoiceNo: map['invoice_no'] as String,
      cashier: map['cashier'] as String,
      subTotal: map['sub_total'] as int,
      discountPercent: (map['discount_percent'] as num).toDouble(),
      discountAmount: map['discount_amount'] as int,
      taxPercent: (map['tax_percent'] as num).toDouble(),
      taxAmount: map['tax_amount'] as int,
      adjustment: map['adjustment'] as int,
      grandTotal: map['grand_total'] as int,
      payMethod: PayMethodLabel.fromString(map['pay_method'] as String),
      amountPaid: map['amount_paid'] as int,
      changeAmount: map['change_amount'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
      items: items,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_no': invoiceNo,
      'cashier': cashier,
      'sub_total': subTotal,
      'discount_percent': discountPercent,
      'discount_amount': discountAmount,
      'tax_percent': taxPercent,
      'tax_amount': taxAmount,
      'adjustment': adjustment,
      'grand_total': grandTotal,
      'pay_method': payMethod.label,
      'amount_paid': amountPaid,
      'change_amount': changeAmount,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
