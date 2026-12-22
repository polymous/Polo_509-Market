import 'package:flutter/material.dart';

import '../models/product.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'cart_screen.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen(this.product, {super.key});

  final Product product;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  String? _size;
  int _quantity = 1;
  bool _sizeMissing = false;

  Product get product => widget.product;

  void _add() {
    final size = _size;
    if (size == null) {
      setState(() => _sizeMissing = true);
      return;
    }
    AppScope.of(context).addToCart(product, size, quantity: _quantity);
    final navigator = Navigator.of(context);
    showMessage(
      context,
      'Ajoute nan panye a',
      action: SnackBarAction(
        label: 'Wè panye',
        onPressed:
            () => navigator.push(
              MaterialPageRoute<void>(builder: (_) => const CartScreen()),
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(wide ? '' : product.name),
        actions: [
          FavoriteButton(product),
          const CartButton(),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: MaxWidth(
          child:
              wide
                  ? Padding(
                    padding: const EdgeInsets.all(32),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(Brand.radius),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: ProductImage(product, large: true),
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _info(),
                              const SizedBox(height: 32),
                              _buyRow(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                  : Column(
                    children: [
                      AspectRatio(
                        aspectRatio: 1.1,
                        child: ProductImage(product, large: true),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: _info(),
                      ),
                    ],
                  ),
        ),
      ),
      bottomNavigationBar:
          wide
              ? null
              : DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: _buyRow(),
                  ),
                ),
              ),
    );
  }

  Widget _info() {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(product.name, style: displayStyle(context, 28)),
        const SizedBox(height: 6),
        Text(
          product.detail,
          style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        Text(
          '\$${product.price}',
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 28),
        const Text(
          'Gwosè',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        SizePicker(
          sizes: product.sizes,
          selected: _size,
          onSelected:
              (size) => setState(() {
                _size = size;
                _sizeMissing = false;
              }),
        ),
        if (_sizeMissing) ...[
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Text(
              'Chwazi yon gwosè anvan ou ajoute l nan panye a.',
              style: TextStyle(
                color: scheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        const SizedBox(height: 28),
        const Text(
          'Deskripsyon',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          product.description,
          style: TextStyle(
            fontSize: 16,
            height: 1.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buyRow() => Row(
    children: [
      QuantityStepper(
        value: _quantity,
        onChanged: (value) => setState(() => _quantity = value),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: FilledButton(
          onPressed: _add,
          child: const Text('Ajoute nan panye', textAlign: TextAlign.center),
        ),
      ),
    ],
  );
}
