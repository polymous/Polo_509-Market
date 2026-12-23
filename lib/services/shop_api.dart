import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/order.dart';

/// Something went wrong, with a [message] the customer can read.
class ApiException implements Exception {
  const ApiException(this.message);

  final String message;
}

/// What the server can do now. It depends on which keys are set in Vercel.
class Features {
  const Features({
    this.online = false,
    this.moncash = false,
    this.htgRate = 0,
    this.maxHtg = 0,
  });

  Features.fromJson(Map<String, dynamic> json)
    : online = json['online'] as bool,
      moncash = json['moncash'] as bool,
      htgRate = json['htgRate'] as num,
      maxHtg = json['maxHtg'] as int;

  /// Accounts and orders are saved on the server.
  final bool online;
  final bool moncash;

  /// Gourdes for one US dollar.
  final num htgRate;

  /// The most MonCash accepts at once.
  final int maxHtg;

  int toHtg(int usd) => (usd * htgRate).ceil();
}

/// A logged-in customer.
class Profile {
  Profile.fromJson(Map<String, dynamic> json)
    : email = json['email'] as String,
      favorites = (json['favorites'] as List).cast<String>().toSet(),
      orders = [
        for (final order in json['orders'] as List)
          Order.fromJson(order as Map<String, dynamic>),
      ];

  final String email;
  final Set<String> favorites;
  final List<Order> orders;
}

/// Talks to the backend in `server/`. The browser keeps the login in a cookie
/// that this code never sees.
class ShopApi {
  ShopApi([http.Client? client]) : _client = client ?? http.Client();

  final http.Client _client;

  Future<(Features, Profile?)> session() async {
    final data = await _send('GET', 'session');
    return (
      Features.fromJson(data['features'] as Map<String, dynamic>),
      data['user'] == null ? null : _profile(data),
    );
  }

  Future<Profile> login(String email, String password, Set<String> favorites) =>
      _enter('session', email, password, favorites);

  Future<Profile> signup(
    String email,
    String password,
    Set<String> favorites,
  ) => _enter('account', email, password, favorites);

  Future<void> logout() => _send('DELETE', 'session');

  Future<void> setFavorite(String id, bool favorite) => _send(
    'POST',
    'favorites',
    {
      favorite ? 'add' : 'remove': [id],
    },
  );

  Future<Order> placeOrder(Map<String, dynamic> order) async =>
      _order(await _send('POST', 'orders', order));

  Future<Order> order(String token) async =>
      _order(await _send('GET', 'orders?token=$token'));

  Future<Profile> _enter(
    String path,
    String email,
    String password,
    Set<String> favorites,
  ) async => _profile(
    await _send('POST', path, {
      'email': email,
      'password': password,
      'favorites': favorites.toList(),
    }),
  );

  Profile _profile(Map<String, dynamic> data) =>
      Profile.fromJson(data['user'] as Map<String, dynamic>);

  Order _order(Map<String, dynamic> data) =>
      Order.fromJson(data['order'] as Map<String, dynamic>);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final request = http.Request(method, Uri.base.resolve('/api/$path'));
    if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    try {
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 40));
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode < 300) return data;
      throw ApiException(data['error'] as String);
    } on ApiException {
      rethrow;
    } catch (_) {
      // No connection, too slow, or an answer that is not from our server.
      throw const ApiException('Pa gen koneksyon. Verifye entènèt ou.');
    }
  }
}
