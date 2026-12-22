import 'package:flutter/material.dart';

import '../models/product.dart';

class CartLine {
  CartLine({required this.product, required this.size, this.quantity = 1});

  final Product product;
  final String size;
  int quantity;

  int get total => product.price * quantity;
}

class Order {
  const Order({
    required this.number,
    required this.name,
    required this.phone,
    required this.address,
    required this.itemCount,
    required this.total,
  });

  final int number;
  final String name;
  final String phone;
  final String address;
  final int itemCount;
  final int total;
}

/// Everything the screens share: account, cart, favorites, orders and theme.
///
/// This lives in memory only. Accounts are still a demo (see [_users]) and
/// must be replaced by a real backend before the app goes public.
class AppState extends ChangeNotifier {
  static const maxQuantity = 10;

  // ---- Account (demo) ----
  final Map<String, String> _users = {'admin@gmail.com': '12345678'};
  String? _email;

  String? get email => _email;
  bool get isLoggedIn => _email != null;

  bool login(String email, String password) {
    final key = email.trim().toLowerCase();
    if (!_users.containsKey(key) || _users[key] != password) return false;
    _email = key;
    notifyListeners();
    return true;
  }

  bool signup(String email, String password) {
    final key = email.trim().toLowerCase();
    if (_users.containsKey(key)) return false;
    _users[key] = password;
    _email = key;
    notifyListeners();
    return true;
  }

  void logout() {
    _email = null;
    _cart.clear();
    _favorites.clear();
    _orders.clear();
    notifyListeners();
  }

  // ---- Cart ----
  final List<CartLine> _cart = [];

  List<CartLine> get cart => List.unmodifiable(_cart);
  int get cartCount => _cart.fold(0, (sum, line) => sum + line.quantity);
  int get cartTotal => _cart.fold(0, (sum, line) => sum + line.total);

  /// The same product in the same size shares one line.
  void addToCart(Product product, String size, {int quantity = 1}) {
    final existing =
        _cart
            .where((l) => l.product.id == product.id && l.size == size)
            .firstOrNull;
    if (existing == null) {
      _cart.add(CartLine(product: product, size: size, quantity: quantity));
    } else {
      existing.quantity = (existing.quantity + quantity).clamp(1, maxQuantity);
    }
    notifyListeners();
  }

  void setQuantity(CartLine line, int quantity) {
    line.quantity = quantity.clamp(1, maxQuantity);
    notifyListeners();
  }

  /// Returns where the line was, so it can be put back by [restoreLine].
  int removeLine(CartLine line) {
    final index = _cart.indexOf(line);
    _cart.remove(line);
    notifyListeners();
    return index;
  }

  void restoreLine(CartLine line, int index) {
    _cart.insert(index.clamp(0, _cart.length), line);
    notifyListeners();
  }

  // ---- Favorites ----
  final Set<String> _favorites = {};

  bool isFavorite(Product product) => _favorites.contains(product.id);

  void toggleFavorite(Product product) {
    if (!_favorites.remove(product.id)) _favorites.add(product.id);
    notifyListeners();
  }

  // ---- Orders (demo) ----
  final List<Order> _orders = [];

  List<Order> get orders => List.unmodifiable(_orders.reversed);

  Order placeOrder({
    required String name,
    required String phone,
    required String address,
  }) {
    final order = Order(
      number: _orders.length + 1,
      name: name,
      phone: phone,
      address: address,
      itemCount: cartCount,
      total: cartTotal,
    );
    _orders.add(order);
    _cart.clear();
    notifyListeners();
    return order;
  }

  // ---- Theme ----
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  void setDarkMode(bool dark) {
    _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}

/// Gives every screen access to [AppState] and rebuilds it on changes.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
