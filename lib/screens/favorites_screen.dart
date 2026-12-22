import 'package:flutter/material.dart';

import '../data/products.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/product_grid.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key, required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final favorites = products.where(state.isFavorite).toList();
    final margin = isWide(context) ? 32.0 : 16.0;
    return Scaffold(
      appBar: AppBar(title: const Text('Favori')),
      body:
          favorites.isEmpty
              ? EmptyState(
                icon: Icons.favorite_border,
                title: 'Ou poko gen favori',
                message: 'Peze kè ki sou yon pwodwi pou jwenn li isit la.',
                actionLabel: 'Gade pwodwi yo',
                onAction: onBrowse,
              )
              : MaxWidth(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(margin, 8, margin, 32),
                      sliver: ProductGrid(products: favorites),
                    ),
                  ],
                ),
              ),
    );
  }
}
