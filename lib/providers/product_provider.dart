// lib/providers/product_provider.dart
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart';
import '../services/product_service.dart';

class ProductProvider extends ChangeNotifier {
  final ProductService _service = ProductService();
  final _uuid = const Uuid();

  List<Product> _products = [];
  bool _isLoading = false;
  Map<String, dynamic> _stats = {};

  List<Product> get products => _products;
  bool get isLoading => _isLoading;
  Map<String, dynamic> get stats => _stats;

  List<ProductGroup> get availableGroups {
    final set = _products.map((p) => p.group).toSet().toList();
    set.sort((a, b) => a.label.compareTo(b.label));
    return set;
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners();
    _products = await _service.getAllProducts();
    _stats = await _service.getStats();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addProduct(Product product) async {
    final newProduct = product.copyWith(id: _uuid.v4());
    await _service.insertProduct(newProduct);
    await loadProducts();
  }

  Future<void> editProduct(Product product) async {
    await _service.updateProduct(product);
    await loadProducts();
  }

  Future<void> removeProduct(String id) async {
    await _service.deleteProduct(id);
    await loadProducts();
  }

  void applyStockReduction(Map<String, int> soldQuantities) {
    _products = _products.map((p) {
      if (soldQuantities.containsKey(p.id)) {
        return p.copyWith(stock: p.stock - soldQuantities[p.id]!);
      }
      return p;
    }).toList();
    notifyListeners();
  }
}
