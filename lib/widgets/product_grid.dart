import 'package:flutter/material.dart';

import '../models/product.dart';
import '../screens/detail_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, required this.products});

  final List<Product> products;

  @override
  Widget build(BuildContext context) => SliverGrid.builder(
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 290,
      mainAxisExtent: 304,
      crossAxisSpacing: 16,
      mainAxisSpacing: 24,
    ),
    itemCount: products.length,
    itemBuilder: (_, i) => ProductCard(products[i]),
  );
}

class ProductCard extends StatelessWidget {
  const ProductCard(this.product, {super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(Brand.radius),
      onTap:
          () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => DetailScreen(product)),
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Brand.radius),
                    child: ProductImage(product),
                  ),
                ),
                Positioned(top: 4, right: 4, child: FavoriteButton(product)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            product.detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  '\$${product.price}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => showSizeSheet(context, product),
                child: const Text(
                  'Achte',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Quick buy from the grid: one tap on a size puts it in the cart.
void showSizeSheet(BuildContext context, Product product) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder:
        (sheet) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${product.price}',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Chwazi gwosè ou',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                SizePicker(
                  sizes: product.sizes,
                  selected: null,
                  onSelected: (size) {
                    AppScope.of(context).addToCart(product, size);
                    Navigator.of(sheet).pop();
                    showMessage(context, '${product.name} ($size) nan panye a');
                  },
                ),
              ],
            ),
          ),
        ),
  );
}
