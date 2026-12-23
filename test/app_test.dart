import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:polo_509_market/data/products.dart';
import 'package:polo_509_market/main.dart';
import 'package:polo_509_market/models/order.dart';
import 'package:polo_509_market/services/links.dart';
import 'package:polo_509_market/services/shop_api.dart';
import 'package:polo_509_market/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A tiny version of `server/`. The real one has its own tests in `test_api/`.
class FakeServer {
  FakeServer({this.online = true, this.moncash = false});

  final bool online;
  final bool moncash;
  bool reachable = true;
  bool loggedIn = false;
  final favorites = <String>{};
  final orders = <String, Map<String, dynamic>>{};
  final placed = <Map<String, dynamic>>[];

  /// Saves the next order but loses the answer, like a bad connection.
  bool loseNextAnswer = false;

  late final api = ShopApi(MockClient(_answer));

  Map<String, dynamic> get _user => {
    'email': 'marie@mail.com',
    'favorites': favorites.toList(),
    'orders': <Object>[],
  };

  Future<http.Response> _answer(http.Request request) async {
    if (!reachable) throw http.ClientException('offline');
    http.Response reply(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
    );
    final body = request.body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;
    switch ('${request.method} ${request.url.path}') {
      case 'GET /api/session':
        return reply({
          'features': {
            'online': online,
            'moncash': moncash,
            'htgRate': 131,
            'maxHtg': 75000,
          },
          'user': loggedIn ? _user : null,
        });
      case 'DELETE /api/session':
        loggedIn = false;
        return reply({});
      case 'POST /api/session' || 'POST /api/account':
        if (body['password'] != 'abcdefgh') {
          return reply({'error': 'Imèl oswa modpas pa kòrèk'}, 401);
        }
        loggedIn = true;
        favorites.addAll((body['favorites'] as List).cast());
        return reply({'user': _user});
      case 'POST /api/favorites':
        favorites
          ..addAll((body['add'] as List? ?? const []).cast())
          ..removeAll(body['remove'] as List? ?? const []);
        return reply({'favorites': favorites.toList()});
      case 'POST /api/orders':
        placed.add(body);
        final payment = body['payment'] as String;
        final order = orders.putIfAbsent(
          body['token'] as String,
          () => {
            ...body,
            'number': 1001 + orders.length,
            'totalHtg': payment == 'moncash'
                ? (body['total'] as int) * 131
                : null,
            'status': payment == 'moncash' ? 'awaiting_payment' : 'new',
            'payUrl': payment == 'moncash' ? 'https://moncash.test/pay' : null,
            'notified': payment == 'whatsapp',
          },
        );
        if (loseNextAnswer) {
          loseNextAnswer = false;
          throw http.ClientException('lost');
        }
        return reply({'order': order}, 201);
      case 'GET /api/orders':
        return reply({'order': orders[request.url.queryParameters['token']]});
    }
    return reply({'error': 'Not found'}, 404);
  }
}

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  final opened = <Uri>[];
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadProducts();
    openLink = (uri, {bool sameTab = false}) async => opened.add(uri);
  });
  setUp(() {
    opened.clear();
    SharedPreferences.setMockInitialValues({});
  });

  Future<AppState> newState(FakeServer server) async {
    final state = AppState(
      api: server.api,
      store: await SharedPreferences.getInstance(),
    );
    await state.connect();
    return state;
  }

  Future<Order> order(AppState state, PaymentMethod payment) =>
      state.placeOrder(
        name: 'Marie',
        phone: '37123456',
        address: 'Delmas 33',
        payment: payment,
      );

  group('AppState', () {
    test('same product and size share a line, other sizes do not', () {
      final state = AppState()
        ..addToCart(products[0], '42')
        ..addToCart(products[0], '42', quantity: 2)
        ..addToCart(products[0], '43');
      expect(state.cart.length, 2);
      expect(state.cartCount, 4);
      expect(state.cartTotal, products[0].price * 4);
    });

    test('a removed line can be put back in place', () {
      final state = AppState()
        ..addToCart(products[0], '42')
        ..addToCart(products[1], '40');
      final line = state.cart.first;
      state.restoreLine(line, state.removeLine(line));
      expect(state.cart.first, line);
    });

    test('a visitor keeps cart, favorites and orders after a reload', () async {
      final server = FakeServer();
      final first = await newState(server);
      await first.toggleFavorite(products[2]);
      first.addToCart(products[0], '42');
      await order(first, PaymentMethod.whatsapp);
      first.addToCart(products[4], 'M', quantity: 3);

      final second = await newState(server);
      expect(second.cart.single.product.id, '5');
      expect(second.cartCount, 3);
      expect(second.isFavorite(products[2]), isTrue);
      expect(second.orders.single.number, 1001);
    });

    test('favorites follow the account, not the device', () async {
      final server = FakeServer()..favorites.add('7');
      final phone = await newState(server);
      await phone.toggleFavorite(products[0]);
      await phone.login('marie@mail.com', 'abcdefgh');
      expect(server.favorites, {'7', '1'});
      await phone.toggleFavorite(products[6]);
      expect(server.favorites, {'1'});
      await phone.logout();
      expect(phone.isFavorite(products[0]), isFalse);

      SharedPreferences.setMockInitialValues({});
      final computer = await newState(server);
      await computer.login('marie@mail.com', 'abcdefgh');
      expect(computer.isFavorite(products[0]), isTrue);
    });

    test('a heart goes back when it could not be saved', () async {
      final server = FakeServer()..loggedIn = true;
      final state = await newState(server);
      server.reachable = false;
      await expectLater(
        state.toggleFavorite(products[0]),
        throwsA(isA<ApiException>()),
      );
      await pumpEventQueue();
      expect(state.isFavorite(products[0]), isFalse);
    });

    test('retrying after a lost answer does not order twice', () async {
      final server = FakeServer()..loseNextAnswer = true;
      final state = (await newState(server))..addToCart(products[0], '42');
      await expectLater(
        order(state, PaymentMethod.whatsapp),
        throwsA(isA<ApiException>()),
      );
      expect(state.cart, isNotEmpty);
      await order(state, PaymentMethod.whatsapp);
      expect(server.placed.length, 2);
      expect(server.orders.length, 1);

      state.addToCart(products[0], '42');
      await order(state, PaymentMethod.whatsapp);
      expect(server.orders.length, 2, reason: 'buying again is a new order');
    });

    test('MonCash empties the cart only once paid', () async {
      final server = FakeServer(moncash: true);
      final state = (await newState(server))..addToCart(products[0], '42');
      final placed = await order(state, PaymentMethod.moncash);
      state.leaveToPay(placed);

      final back = await newState(server);
      final waiting = back.takeReturningOrder()!;
      expect(back.takeReturningOrder(), isNull);
      expect(back.cart, isNotEmpty);
      server.orders[waiting.token]!['status'] = 'paid';
      expect((await back.refreshOrder(waiting)).status, OrderStatus.paid);
      expect(back.cart, isEmpty);
    });
  });

  test('search ignores accents and case', () {
    expect(products.where((p) => p.matches('BRESIL')).single.id, '5');
    expect(products.where((p) => p.matches('soulye')).length, 5);
  });

  Future<void> open(WidgetTester tester, AppState state) async {
    await tester.pumpWidget(AutoMarketApp(state: state));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> fillCheckout(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).at(0), 'Marie');
    await tester.enterText(find.byType(TextFormField).at(1), '3712 3456');
    await tester.enterText(find.byType(TextFormField).at(2), 'Delmas 33');
    await tester.pumpAndSettle();
  }

  for (final size in const [Size(320, 640), Size(390, 844), Size(1280, 800)]) {
    testWidgets('browse, buy and check out at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final state = AppState(api: FakeServer().api);
      await open(tester, state);

      await tap(tester, find.text('Lis pwodwi'));
      await tester.enterText(find.byType(TextField), 'converse');
      await tester.pumpAndSettle();
      await tap(tester, find.text('Converse Chuck Taylor'));

      // Adding without a size explains what is missing.
      await tap(tester, find.text('Ajoute nan panye'));
      expect(state.cart, isEmpty);
      expect(find.textContaining('Chwazi yon gwosè'), findsOneWidget);

      await tap(tester, find.text('42'));
      await tap(tester, find.text('Ajoute nan panye'));
      expect(state.cartTotal, 80);

      await tap(tester, find.byTooltip('Panye'));
      await tap(tester, find.byTooltip('Ajoute youn'));
      expect(state.cartTotal, 160);

      await tap(tester, find.byTooltip('Retire nan panye'));
      expect(state.cart, isEmpty);
      await tap(tester, find.text('Remete l'));
      expect(state.cartTotal, 160);

      await tap(tester, find.text('Pase kòmand'));
      expect(find.text('MonCash'), findsNothing, reason: 'not set up');

      // An error disappears as soon as the field is right.
      await tap(tester, find.text('Konfime kòmand'));
      expect(find.text('Ranpli chan sa a'), findsNWidgets(2));
      await fillCheckout(tester);
      expect(find.text('Ranpli chan sa a'), findsNothing);

      await tap(tester, find.text('Konfime kòmand'));
      expect(find.text('Mèsi, Marie!'), findsOneWidget);
      expect(state.cart, isEmpty);
      expect(state.orders.single.total, 160);
      await tap(tester, find.text('Ekri nou sou WhatsApp'));
      expect(opened.single.path, '/$shopWhatsApp');

      await tap(tester, find.text('Tounen nan boutik la'));
      expect(find.text('Rad pou tout peyi a!'), findsOneWidget);
    });

    testWidgets('pay with MonCash and come back at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final server = FakeServer(moncash: true);
      final store = await SharedPreferences.getInstance();
      var state = AppState(api: server.api, store: store)
        ..addToCart(products[0], '42');
      await open(tester, state);
      await tap(tester, find.text('Lis pwodwi'));
      await tap(tester, find.text('Panye'));
      await tap(tester, find.text('Pase kòmand'));
      expect(find.text('Peye 15720 goud kounye a'), findsOneWidget);
      await fillCheckout(tester);
      await tap(tester, find.text('Kontinye sou MonCash'));
      expect(opened.single.host, 'moncash.test');
      expect(find.text('N ap tann peman ou'), findsOneWidget);

      // MonCash sends the customer back: the app starts again.
      await tester.pumpWidget(const SizedBox());
      state = AppState(api: server.api, store: store);
      await open(tester, state);
      expect(find.text('N ap tann peman ou'), findsOneWidget);
      expect(state.cart, isNotEmpty);

      server.orders.values.single['status'] = 'paid';
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Mèsi, Marie!'), findsOneWidget);
      expect(state.cart, isEmpty);
    });
  }

  testWidgets('MonCash is not offered above its limit', (tester) async {
    final state = AppState(api: FakeServer(moncash: true).api)
      ..addToCart(products[3], '42', quantity: 3);
    await open(tester, state);
    await tap(tester, find.text('Lis pwodwi'));
    await tap(tester, find.text('Panye'));
    await tap(tester, find.text('Pase kòmand'));
    expect(find.text('Pa ka pase 75000 goud'), findsOneWidget);
    expect(find.text('Konfime kòmand'), findsOneWidget);
  });

  testWidgets('without a server, the order goes out on WhatsApp', (
    tester,
  ) async {
    final state = AppState(api: (FakeServer()..reachable = false).api)
      ..addToCart(products[4], 'M', quantity: 2);
    await open(tester, state);
    await tap(tester, find.text('Lis pwodwi'));
    await tap(tester, find.text('Panye'));
    await tap(tester, find.text('Pase kòmand'));
    await fillCheckout(tester);
    await tap(tester, find.text('Konfime kòmand'));
    await tap(tester, find.text('Voye l sou WhatsApp'));
    final text = opened.single.queryParameters['text']!;
    expect(text, contains('2 × Maillot Brésil, gwosè M: \$180'));
    expect(text, contains('Delmas 33'));
  });

  testWidgets('login shows one clear error, then opens the shop', (
    tester,
  ) async {
    final state = AppState(api: FakeServer().api);
    await open(tester, state);
    await tap(tester, find.text('Konekte'));

    final submit = find.widgetWithText(FilledButton, 'Konekte');
    await tester.enterText(find.byType(TextFormField).at(0), 'marie@mail.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-password');
    await tap(tester, submit);
    expect(find.text('Imèl oswa modpas pa kòrèk'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), 'abcdefgh');
    await tap(tester, submit);
    expect(state.isLoggedIn, isTrue);
    expect(find.text('Rad pou tout peyi a!'), findsOneWidget);
  });

  testWidgets('a logged-in customer goes straight to the shop', (tester) async {
    await open(tester, AppState(api: (FakeServer()..loggedIn = true).api));
    expect(find.text('Rad pou tout peyi a!'), findsOneWidget);
  });
}
