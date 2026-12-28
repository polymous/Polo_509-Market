import 'package:flutter/material.dart';

enum ProductCategory {
  shoes('Soulye', Icons.directions_run),
  jerseys('Mayo', Icons.checkroom),
  accessories('Akseswa', Icons.style),
  care('Swen', Icons.spa);

  const ProductCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.detail,
    required this.description,
    required this.image,
    required this.sizes,
  });

  factory Product.fromJson(Map<String, dynamic> json, List<String> sizes) =>
      Product(
        id: json['id'] as String,
        name: json['name'] as String,
        category: ProductCategory.values.byName(json['category'] as String),
        price: json['price'] as int,
        detail: json['detail'] as String,
        description: json['description'] as String,
        image: json['image'] as String,
        sizes: sizes,
      );

  final String id;
  final String name;
  final ProductCategory category;
  final int price;
  final String detail;
  final String description;
  final String image;
  final List<String> sizes;

  /// Unsplash can serve a sharper version for the detail page.
  String get largeImage => image.replaceFirst('w=400&h=400', 'w=1000&h=1000');

  bool matches(String query) {
    final words = _plain(query).split(' ').where((w) => w.isNotEmpty);
    final text = _plain('$name $detail ${category.label}');
    return words.every(text.contains);
  }

  /// Lowercase without accents, so "bresil" finds "Brésil".
  static String _plain(String value) {
    const accents = {
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ò': 'o',
      'ó': 'o',
      'ô': 'o',
      'à': 'a',
      'á': 'a',
      'ã': 'a',
      'í': 'i',
      'ï': 'i',
      'ú': 'u',
      'ç': 'c',
    };
    return value.toLowerCase().split('').map((c) => accents[c] ?? c).join();
  }
}
