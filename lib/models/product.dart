// lib/models/product.dart

// ── Unit satuan barang ──
enum ProductUnit { pcs, pak, dus, kg, gram, liter, ml, karton, lusin, rim, botol, sachet }

extension ProductUnitExt on ProductUnit {
  String get label {
    const labels = {
      ProductUnit.pcs: 'PCS', ProductUnit.pak: 'PAK', ProductUnit.dus: 'DUS',
      ProductUnit.kg: 'KG', ProductUnit.gram: 'GR', ProductUnit.liter: 'LTR',
      ProductUnit.ml: 'ML', ProductUnit.karton: 'KTN', ProductUnit.lusin: 'LSN',
      ProductUnit.rim: 'RIM', ProductUnit.botol: 'BTL', ProductUnit.sachet: 'SCH',
    };
    return labels[this]!;
  }

  static ProductUnit fromString(String s) =>
      ProductUnit.values.firstWhere((e) => e.label == s, orElse: () => ProductUnit.pcs);
}

// ── Grup / kategori besar ──
enum ProductGroup {
  bahanPokok, makanan, minuman, snack, rumahTangga, kebersihan,
  obatKesehatan, kosmetik, rokok, frozen, lainnya
}

extension ProductGroupExt on ProductGroup {
  String get label {
    const labels = {
      ProductGroup.bahanPokok: 'Bahan Pokok',
      ProductGroup.makanan: 'Makanan',
      ProductGroup.minuman: 'Minuman',
      ProductGroup.snack: 'Snack & Camilan',
      ProductGroup.rumahTangga: 'Rumah Tangga',
      ProductGroup.kebersihan: 'Kebersihan',
      ProductGroup.obatKesehatan: 'Obat & Kesehatan',
      ProductGroup.kosmetik: 'Kosmetik',
      ProductGroup.rokok: 'Rokok',
      ProductGroup.frozen: 'Frozen Food',
      ProductGroup.lainnya: 'Lainnya',
    };
    return labels[this]!;
  }

  String get emoji {
    const emojis = {
      ProductGroup.bahanPokok: '🌾', ProductGroup.makanan: '🍱',
      ProductGroup.minuman: '🥤', ProductGroup.snack: '🍿',
      ProductGroup.rumahTangga: '🏠', ProductGroup.kebersihan: '🧹',
      ProductGroup.obatKesehatan: '💊', ProductGroup.kosmetik: '💄',
      ProductGroup.rokok: '🚬', ProductGroup.frozen: '🧊',
      ProductGroup.lainnya: '📦',
    };
    return emojis[this]!;
  }

  static ProductGroup fromString(String s) =>
      ProductGroup.values.firstWhere((e) => e.label == s, orElse: () => ProductGroup.lainnya);
}

class Product {
  final String id;
  final String name;
  final int buyPrice;   // harga beli / harga bersih / modal
  final int sellPrice;  // harga jual / harga kotor
  final int stock;
  final int minStock;   // stok minimum (trigger alert)
  final String emoji;
  final ProductUnit unit;
  final ProductGroup group;
  final String? barcode;
  final String? description;

  const Product({
    required this.id,
    required this.name,
    required this.buyPrice,
    required this.sellPrice,
    required this.stock,
    this.minStock = 10,
    this.emoji = '📦',
    this.unit = ProductUnit.pcs,
    this.group = ProductGroup.lainnya,
    this.barcode,
    this.description,
  });

  // Hitung keuntungan & margin
  int get profit => sellPrice - buyPrice;
  double get marginPercent => buyPrice > 0 ? (profit / buyPrice) * 100 : 0;
  bool get isLowStock => stock <= minStock;
  bool get isOutOfStock => stock <= 0;

  // Harga jual yang dipakai di kasir (tetap sellPrice)
  int get price => sellPrice;

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      buyPrice: map['buy_price'] as int? ?? map['price'] as int? ?? 0,
      sellPrice: map['sell_price'] as int? ?? map['price'] as int? ?? 0,
      stock: map['stock'] as int,
      minStock: map['min_stock'] as int? ?? 10,
      emoji: map['emoji'] as String? ?? '📦',
      unit: ProductUnitExt.fromString(map['unit'] as String? ?? 'PCS'),
      group: ProductGroupExt.fromString(map['group_name'] as String? ?? 'Lainnya'),
      barcode: map['barcode'] as String?,
      description: map['description'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'buy_price': buyPrice,
    'sell_price': sellPrice,
    'stock': stock,
    'min_stock': minStock,
    'emoji': emoji,
    'unit': unit.label,
    'group_name': group.label,
    'barcode': barcode,
    'description': description,
  };

  Product copyWith({
    String? id, String? name, int? buyPrice, int? sellPrice,
    int? stock, int? minStock, String? emoji,
    ProductUnit? unit, ProductGroup? group,
    String? barcode, String? description,
  }) => Product(
    id: id ?? this.id, name: name ?? this.name,
    buyPrice: buyPrice ?? this.buyPrice, sellPrice: sellPrice ?? this.sellPrice,
    stock: stock ?? this.stock, minStock: minStock ?? this.minStock,
    emoji: emoji ?? this.emoji, unit: unit ?? this.unit,
    group: group ?? this.group, barcode: barcode ?? this.barcode,
    description: description ?? this.description,
  );
}
