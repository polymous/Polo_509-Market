import 'package:flutter/material.dart';

import '../models/product.dart';
import '../screens/cart_screen.dart';
import '../services/shop_api.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Screens at least this wide use side navigation and two-column layouts.
const wideBreakpoint = 840.0;

bool isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= wideBreakpoint;

void showMessage(BuildContext context, String text, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        action: action,
        persist: false,
        duration: Duration(seconds: action == null ? 2 : 4),
      ),
    );
}

/// Why a form was refused. Screen readers announce it.
class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: TextStyle(
        color: Theme.of(context).colorScheme.error,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Centers content and stops it from stretching on large screens.
class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, this.width = 1160, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}

/// Product photo with a loading state and a fallback when it can't load.
class ProductImage extends StatelessWidget {
  const ProductImage(this.product, {super.key, this.large = false});

  final Product product;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Center(
      child: Icon(
        product.category.icon,
        size: large ? 72 : 32,
        color: scheme.outline,
      ),
    );
    return ColoredBox(
      color: scheme.surfaceContainer,
      child: SizedBox.expand(
        child: product.image.startsWith('assets/')
            ? Image.asset(
                product.image,
                fit: BoxFit.cover,
                semanticLabel: product.name,
                errorBuilder: (_, _, _) => placeholder,
              )
            : Image.network(
                large ? product.largeImage : product.image,
                fit: BoxFit.cover,
                // A light tint so photos on white still read as a tile.
                color: const Color(0xFFF0F2F8),
                colorBlendMode: BlendMode.multiply,
                semanticLabel: product.name,
                // Some shops block cross-site image reads; show those via HTML.
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : placeholder,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton(this.product, {super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final active = state.isFavorite(product);
    return IconButton(
      tooltip: active ? 'Retire nan favori' : 'Mete nan favori',
      style: IconButton.styleFrom(
        backgroundColor: scheme.surface.withValues(alpha: .92),
        foregroundColor: active ? scheme.secondary : scheme.onSurface,
      ),
      icon: Icon(active ? Icons.favorite : Icons.favorite_border, size: 20),
      onPressed: () async {
        try {
          await state.toggleFavorite(product);
        } on ApiException catch (error) {
          if (context.mounted) showMessage(context, error.message);
        }
      },
    );
  }
}

/// Cart icon with the number of items on it.
class CartIcon extends StatelessWidget {
  const CartIcon({super.key, this.selected = false});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final count = AppScope.of(context).cartCount;
    final scheme = Theme.of(context).colorScheme;
    return Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      backgroundColor: scheme.secondary,
      textColor: scheme.onSecondary,
      child: Icon(selected ? Icons.shopping_bag : Icons.shopping_bag_outlined),
    );
  }
}

class CartButton extends StatelessWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Panye',
    icon: const CartIcon(),
    onPressed: () => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CartScreen())),
  );
}

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      borderRadius: BorderRadius.circular(Brand.radius),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Retire youn',
          icon: const Icon(Icons.remove, size: 18),
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 24,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          tooltip: 'Ajoute youn',
          icon: const Icon(Icons.add, size: 18),
          onPressed: value < AppState.maxQuantity
              ? () => onChanged(value + 1)
              : null,
        ),
      ],
    ),
  );
}

class SizePicker extends StatelessWidget {
  const SizePicker({
    super.key,
    required this.sizes,
    required this.selected,
    required this.onSelected,
  });

  final List<String> sizes;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final size in sizes)
        ChoiceChip(
          label: Text(size),
          selected: size == selected,
          onSelected: (_) => onSelected(size),
        ),
    ],
  );
}

/// Shown when a list has nothing in it, with a way forward.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: scheme.outline),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 24),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
