import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/product.dart';

/// Everything for sale. Filled by [loadProducts] before the app opens.
List<Product> products = const [];

/// Reads `assets/data/products.json`. The server reads the same file, so the
/// price on screen is the price that is charged.
Future<void> loadProducts() async {
  final data =
      jsonDecode(await rootBundle.loadString('assets/data/products.json'))
          as Map<String, dynamic>;
  final sizes = data['sizes'] as Map<String, dynamic>;
  products = [
    for (final item in (data['products'] as List).cast<Map<String, dynamic>>())
      Product.fromJson(item, (sizes[item['category']] as List).cast<String>()),
  ];
}
