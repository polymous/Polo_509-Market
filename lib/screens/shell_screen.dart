import 'package:flutter/material.dart';

import '../widgets/common.dart';
import 'account_screen.dart';
import 'cart_screen.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';

/// Main navigation: bottom bar on phones, side rail on larger screens.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;

  static const _items = [
    (
      label: 'Boutik',
      icon: Icon(Icons.storefront_outlined),
      active: Icon(Icons.storefront),
    ),
    (
      label: 'Favori',
      icon: Icon(Icons.favorite_border),
      active: Icon(Icons.favorite),
    ),
    (label: 'Panye', icon: CartIcon(), active: CartIcon(selected: true)),
    (
      label: 'Kont',
      icon: Icon(Icons.person_outline),
      active: Icon(Icons.person),
    ),
  ];

  void _select(int index) {
    // Messages from one tab must not cover buttons on the next.
    ScaffoldMessenger.of(context).clearSnackBars();
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final pages = IndexedStack(
      index: _index,
      children: [
        const HomeScreen(),
        FavoritesScreen(onBrowse: () => _select(0)),
        CartScreen(onBrowse: () => _select(0)),
        const AccountScreen(),
      ],
    );

    return Scaffold(
      body: Row(
        children: [
          if (wide) ...[
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              groupAlignment: -.9,
              destinations: [
                for (final item in _items)
                  NavigationRailDestination(
                    icon: item.icon,
                    selectedIcon: item.active,
                    label: Text(item.label),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
          ],
          Expanded(child: pages),
        ],
      ),
      bottomNavigationBar:
          wide
              ? null
              : NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _select,
                destinations: [
                  for (final item in _items)
                    NavigationDestination(
                      icon: item.icon,
                      selectedIcon: item.active,
                      label: item.label,
                    ),
                ],
              ),
    );
  }
}
