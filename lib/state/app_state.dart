import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/products.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../services/shop_api.dart';

class CartLine {
  CartLine({required this.product, required this.size, this.quantity = 1});

  final Product product;
  final String size;
  int quantity;

  int get total => product.price * quantity;
}

/// Everything the screens share: account, cart, favorites, orders and theme.
///
/// The account, its favorites and its orders live on the server. The cart, and
/// what a visitor does before logging in, stay on this device in [_store].
class AppState extends ChangeNotifier {
  AppState({ShopApi? api, SharedPreferences? store})
    : _api = api ?? ShopApi(),
      _store = store {
    _readDevice();
  }

  static const maxQuantity = 10;

  final ShopApi _api;
  final SharedPreferences? _store;

  // ---- Opening the app ----

  /// Finishes when we know who is logged in.
  late final Future<void> ready = connect();

  Features _features = const Features();
  bool _connected = false;

  Features get features => _features;

  /// Asks the server who is logged in and what works. Does nothing once known.
  Future<void> connect() async {
    if (_connected) return;
    try {
      final (features, profile) = await _api.session();
      _connected = true;
      _features = features;
      if (profile != null) _enter(profile);
      notifyListeners();
    } on ApiException {
      // The shop still works; checkout tries again.
    }
  }

  // ---- Account ----
  String? _email;

  String? get email => _email;
  bool get isLoggedIn => _email != null;

  /// These three throw an [ApiException] when they fail.
  Future<void> login(String email, String password) async {
    _enter(await _api.login(email, password, _favorites));
    notifyListeners();
  }

  Future<void> signup(String email, String password) async {
    _enter(await _api.signup(email, password, _favorites));
    notifyListeners();
  }

  /// Also empties this device, so the next person sees nothing.
  Future<void> logout() async {
    await _api.logout();
    _email = null;
    _cart.clear();
    _favorites = {};
    _orders.clear();
    _guestOrders.clear();
    _cartOrder = null;
    _changed();
  }

  void _enter(Profile profile) {
    _email = profile.email;
    _favorites = profile.favorites;
    _orders
      ..clear()
      ..addAll(profile.orders);
    for (final order in profile.orders) {
      _emptyCartIfPaid(order);
    }
    _saveDevice();
  }

  // ---- Cart ----
  final List<CartLine> _cart = [];

  List<CartLine> get cart => List.unmodifiable(_cart);
  int get cartCount => _cart.fold(0, (sum, line) => sum + line.quantity);
  int get cartTotal => _cart.fold(0, (sum, line) => sum + line.total);

  void _cartChanged() {
    _cartOrder = null;
    _changed();
  }

  /// The same product in the same size shares one line.
  void addToCart(Product product, String size, {int quantity = 1}) {
    final existing = _cart
        .where((l) => l.product.id == product.id && l.size == size)
        .firstOrNull;
    if (existing == null) {
      _cart.add(CartLine(product: product, size: size, quantity: quantity));
    } else {
      existing.quantity = (existing.quantity + quantity).clamp(1, maxQuantity);
    }
    _cartChanged();
  }

  void setQuantity(CartLine line, int quantity) {
    line.quantity = quantity.clamp(1, maxQuantity);
    _cartChanged();
  }

  /// Returns where the line was, so it can be put back by [restoreLine].
  int removeLine(CartLine line) {
    final index = _cart.indexOf(line);
    _cart.remove(line);
    _cartChanged();
    return index;
  }

  void restoreLine(CartLine line, int index) {
    _cart.insert(index.clamp(0, _cart.length), line);
    _cartChanged();
  }

  // ---- Favorites ----
  Set<String> _favorites = {};
  Future<void> _favoriteQueue = Future.value();

  bool isFavorite(Product product) => _favorites.contains(product.id);

  /// Changes the heart at once and saves it after. If saving fails, the heart
  /// goes back and this throws an [ApiException].
  Future<void> toggleFavorite(Product product) {
    final id = product.id;
    final favorite = !_favorites.contains(id);
    void set(bool value) {
      value ? _favorites.add(id) : _favorites.remove(id);
      _changed();
    }

    set(favorite);
    if (!isLoggedIn) return Future.value();
    // One at a time, so quick taps reach the server in the right order.
    final saving = _favoriteQueue.then((_) => _api.setFavorite(id, favorite));
    _favoriteQueue = saving.catchError((Object _) => set(!favorite));
    return saving;
  }

  // ---- Orders ----
  final List<Order> _orders = [];
  final List<Order> _guestOrders = [];

  /// The unpaid MonCash order made from what is in the cart now.
  String? _cartOrder;

  /// Newest first: the account's orders, then those made without an account.
  List<Order> get orders => [
    ..._orders,
    for (final guest in _guestOrders)
      if (!_orders.any((o) => o.token == guest.token)) guest,
  ];

  String? _attempt;
  String? _attemptToken;

  /// Throws an [ApiException] when the order could not be placed.
  Future<Order> placeOrder({
    required String name,
    required String phone,
    required String address,
    required PaymentMethod payment,
  }) async {
    final items = [
      for (final line in _cart)
        OrderItem(
          id: line.product.id,
          name: line.product.name,
          size: line.size,
          quantity: line.quantity,
          price: line.product.price,
        ),
    ];
    final details = {
      'name': name,
      'phone': phone,
      'address': address,
      'items': items,
      'total': cartTotal,
      'payment': payment.name,
    };
    // Sending the same order again keeps its token, so a retry after a lost
    // connection can never become a second order.
    final attempt = jsonEncode(details);
    if (attempt != _attempt) {
      _attempt = attempt;
      _attemptToken = _newToken();
    }

    final order = _features.online
        ? await _api.placeOrder({...details, 'token': _attemptToken})
        : Order(
            token: _attemptToken!,
            name: name,
            phone: phone,
            address: address,
            items: items,
            total: cartTotal,
            payment: PaymentMethod.whatsapp,
            status: OrderStatus.received,
          );
    _attempt = null;
    _keep(order, isNew: true);
    if (order.payment == PaymentMethod.moncash) {
      // The cart stays full until the money arrives.
      _cartOrder = order.token;
      _emptyCartIfPaid(order);
    } else {
      _cart.clear();
      _cartOrder = null;
    }
    _changed();
    return order;
  }

  /// Gets the newest version of an order, for example after paying.
  Future<Order> refreshOrder(Order order) async {
    if (order.number == null) return order;
    final fresh = await _api.order(order.token);
    _keep(fresh);
    _emptyCartIfPaid(fresh);
    _changed();
    return fresh;
  }

  void _keep(Order order, {bool isNew = false}) {
    for (final list in [_orders, _guestOrders]) {
      final index = list.indexWhere((o) => o.token == order.token);
      if (index >= 0) {
        list[index] = order;
        return;
      }
    }
    if (isNew) (isLoggedIn ? _orders : _guestOrders).insert(0, order);
  }

  void _emptyCartIfPaid(Order order) {
    if (order.token != _cartOrder || order.status != OrderStatus.paid) return;
    _cart.clear();
    _cartOrder = null;
  }

  static String _newToken() {
    final random = Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  // ---- Leaving for MonCash and coming back ----

  /// Remembers which order to show when MonCash sends the customer back.
  void leaveToPay(Order order) =>
      _store?.setString('paying', jsonEncode(order));

  /// The order the customer left to pay, only once.
  Order? takeReturningOrder() {
    final saved = _store?.getString('paying');
    _store?.remove('paying');
    if (saved == null) return null;
    final order = Order.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    return orders.where((o) => o.token == order.token).firstOrNull ?? order;
  }

  // ---- Theme ----
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  void setDarkMode(bool dark) {
    _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    _changed();
  }

  // ---- This device ----

  void _changed() {
    _saveDevice();
    notifyListeners();
  }

  void _saveDevice() => _store?.setString(
    'device',
    jsonEncode({
      'cart': [
        for (final line in _cart)
          {'id': line.product.id, 'size': line.size, 'quantity': line.quantity},
      ],
      'cartOrder': _cartOrder,
      // An account's favorites belong to the account, not to the device.
      'favorites': isLoggedIn ? <String>[] : _favorites.toList(),
      'orders': _guestOrders,
      'dark': _themeMode == ThemeMode.dark,
    }),
  );

  void _readDevice() {
    final saved = _store?.getString('device');
    if (saved == null) return;
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      for (final line in data['cart'] as List) {
        final product = products.where((p) => p.id == line['id']).firstOrNull;
        if (product == null || !product.sizes.contains(line['size'])) continue;
        _cart.add(
          CartLine(
            product: product,
            size: line['size'] as String,
            quantity: line['quantity'] as int,
          ),
        );
      }
      _cartOrder = data['cartOrder'] as String?;
      _favorites = (data['favorites'] as List).cast<String>().toSet();
      _guestOrders.addAll([
        for (final order in data['orders'] as List)
          Order.fromJson(order as Map<String, dynamic>),
      ]);
      if (data['dark'] == true) _themeMode = ThemeMode.dark;
    } catch (_) {
      // Saved by an older version: start fresh.
      _store?.remove('device');
    }
  }
}

/// Gives every screen access to [AppState] and rebuilds it on changes.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
