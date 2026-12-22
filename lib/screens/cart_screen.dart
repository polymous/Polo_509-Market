import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'checkout_screen.dart';
import 'detail_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key, this.onBrowse});

  /// Set when the cart is a tab; otherwise it returns to the shop itself.
  final VoidCallback? onBrowse;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    // Its own messenger keeps "undo" messages above the checkout button.
    return ScaffoldMessenger(
      child: Scaffold(
        appBar: AppBar(title: const Text('Panye')),
        body:
            state.cart.isEmpty
                ? EmptyState(
                  icon: Icons.shopping_bag_outlined,
                  title: 'Panye ou vid',
                  message: 'Pwodwi ou chwazi yo ap parèt isit la.',
                  actionLabel: 'Gade pwodwi yo',
                  onAction:
                      onBrowse ??
                      () => Navigator.of(context).popUntil((r) => r.isFirst),
                )
                : MaxWidth(
                  width: 760,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: state.cart.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (_, i) => _CartTile(state.cart[i]),
                  ),
                ),
        bottomNavigationBar: state.cart.isEmpty ? null : const _Summary(),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(),
        SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Total (${state.cartCount} atik)',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                        Text(
                          '\$${state.cartTotal}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed:
                          () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CheckoutScreen(),
                            ),
                          ),
                      child: const Text('Pase kòmand'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CartTile extends StatelessWidget {
  const _CartTile(this.line);

  final CartLine line;

  void _remove(BuildContext context) {
    final state = AppScope.of(context);
    final index = state.removeLine(line);
    showMessage(
      context,
      '${line.product.name} retire',
      action: SnackBarAction(
        label: 'Remete l',
        onPressed: () => state.restoreLine(line, index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final product = line.product;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap:
                () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DetailScreen(product),
                  ),
                ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Brand.radius),
              child: SizedBox.square(
                dimension: 92,
                child: ProductImage(product),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '\$${line.total}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Gwosè ${line.size}',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    QuantityStepper(
                      value: line.quantity,
                      onChanged:
                          (value) =>
                              AppScope.of(context).setQuantity(line, value),
                    ),
                    IconButton(
                      tooltip: 'Retire nan panye',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _remove(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
