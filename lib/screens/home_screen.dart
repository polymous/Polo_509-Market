import 'package:flutter/material.dart';

import '../data/products.dart';
import '../models/product.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_grid.dart';

enum SortOrder {
  featured('Rekòmande'),
  cheapest('Pri: ba rive wo'),
  priciest('Pri: wo rive ba'),
  name('Non: A rive Z');

  const SortOrder(this.label);

  final String label;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  ProductCategory? _category;
  SortOrder _sort = SortOrder.featured;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Product> get _visible {
    final result = [
      for (final p in products)
        if ((_category == null || p.category == _category) &&
            p.matches(_search.text))
          p,
    ];
    switch (_sort) {
      case SortOrder.featured:
        break;
      case SortOrder.cheapest:
        result.sort((a, b) => a.price.compareTo(b.price));
      case SortOrder.priciest:
        result.sort((a, b) => b.price.compareTo(a.price));
      case SortOrder.name:
        result.sort((a, b) => a.name.compareTo(b.name));
    }
    return result;
  }

  void _reset() => setState(() {
    _search.clear();
    _category = null;
  });

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final wide = isWide(context);
    final margin = wide ? 32.0 : 16.0;

    return SafeArea(
      bottom: false,
      child: MaxWidth(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margin, 16, margin, 0),
              sliver: SliverList.list(
                children: [
                  Text('Polo_509 Market', style: displayStyle(context, 20)),
                  const SizedBox(height: 14),
                  _Hero(wide: wide),
                  const SizedBox(height: 16),
                  _searchField(),
                  const SizedBox(height: 12),
                  _filters(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
            if (visible.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.search_off,
                  title: 'Nou pa jwenn anyen',
                  message: 'Eseye yon lòt mo, oswa gade tout pwodwi yo.',
                  actionLabel: 'Montre tout',
                  onAction: _reset,
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(margin, 0, margin, 32),
                sliver: ProductGrid(products: visible),
              ),
          ],
        ),
      ),
    );
  }

  Widget _searchField() => TextField(
    controller: _search,
    onChanged: (_) => setState(() {}),
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: 'Chèche yon soulye oswa yon mayo',
      prefixIcon: const Icon(Icons.search),
      suffixIcon:
          _search.text.isEmpty
              ? null
              : IconButton(
                tooltip: 'Efase',
                icon: const Icon(Icons.close),
                onPressed: () => setState(_search.clear),
              ),
    ),
  );

  Widget _filters() => Row(
    children: [
      Expanded(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Tout'),
              selected: _category == null,
              onSelected: (_) => setState(() => _category = null),
            ),
            for (final category in ProductCategory.values)
              ChoiceChip(
                label: Text(category.label),
                selected: _category == category,
                onSelected: (_) => setState(() => _category = category),
              ),
          ],
        ),
      ),
      PopupMenuButton<SortOrder>(
        tooltip: 'Triye',
        icon: const Icon(Icons.swap_vert),
        initialValue: _sort,
        onSelected: (value) => setState(() => _sort = value),
        itemBuilder:
            (_) => [
              for (final order in SortOrder.values)
                PopupMenuItem(value: order, child: Text(order.label)),
            ],
      ),
    ],
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(Brand.radius),
    child: SizedBox(
      height: wide ? 280 : 180,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: AssetImage(
              wide
                  ? 'assets/images/hero_wide.jpg'
                  : 'assets/images/hero.jpg',
            ),
            fit: BoxFit.cover,
            alignment: wide ? Alignment.centerRight : const Alignment(.7, -.35),
            excludeFromSemantics: true,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: .56,
              child: Padding(
                padding: EdgeInsets.only(left: wide ? 40 : 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rad pou tout peyi a!',
                      style: displayStyle(
                        context,
                        wide ? 40 : 23,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
