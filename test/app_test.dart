import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:polo_509_market/data/products.dart';
import 'package:polo_509_market/main.dart';
import 'package:polo_509_market/state/app_state.dart';

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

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

    test('login rejects unknown emails and wrong passwords', () {
      final state = AppState();
      expect(state.login('nobody@mail.com', ''), isFalse);
      expect(state.signup('marie@mail.com', 'abcdefgh'), isTrue);
      expect(state.signup('marie@mail.com', 'other-password'), isFalse);
      state.logout();
      expect(state.login('marie@mail.com', 'wrong-password'), isFalse);
      expect(state.login(' Marie@mail.com ', 'abcdefgh'), isTrue);
    });
  });

  test('search ignores accents and case', () {
    expect(products.where((p) => p.matches('BRESIL')).single.id, '5');
    expect(products.where((p) => p.matches('soulye')).length, 5);
  });

  for (final size in const [Size(320, 640), Size(390, 844), Size(1280, 800)]) {
    testWidgets('browse, buy and check out at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final state = AppState();
      await tester.pumpWidget(AutoMarketApp(state: state));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Lis pwodwi'));
      await tester.enterText(find.byType(TextField), 'converse');
      await tester.pumpAndSettle();
      await tap(find.text('Converse Chuck Taylor'));

      // Adding without a size explains what is missing.
      await tap(find.text('Ajoute nan panye'));
      expect(state.cart, isEmpty);
      expect(find.textContaining('Chwazi yon gwosè'), findsOneWidget);

      await tap(find.text('42'));
      await tap(find.text('Ajoute nan panye'));
      expect(state.cartTotal, 80);

      await tap(find.byTooltip('Panye'));
      await tap(find.byTooltip('Ajoute youn'));
      expect(state.cartTotal, 160);

      await tap(find.byTooltip('Retire nan panye'));
      expect(state.cart, isEmpty);
      await tap(find.text('Remete l'));
      expect(state.cartTotal, 160);

      await tap(find.text('Pase kòmand'));
      await tester.enterText(find.byType(TextFormField).at(0), 'Marie');
      await tester.enterText(find.byType(TextFormField).at(1), '3712 3456');
      await tester.enterText(find.byType(TextFormField).at(2), 'Delmas 33');
      await tap(find.text('Konfime kòmand'));
      expect(find.text('Mèsi, Marie!'), findsOneWidget);
      expect(state.cart, isEmpty);
      expect(state.orders.single.total, 160);

      await tap(find.text('Tounen nan boutik la'));
      expect(find.text('Rad pou tout peyi a!'), findsOneWidget);
    });
  }

  testWidgets('login shows one clear error, then opens the shop', (
    tester,
  ) async {
    final state = AppState()
      ..signup('marie@mail.com', 'abcdefgh')
      ..logout();
    await tester.pumpWidget(AutoMarketApp(state: state));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Konekte'));
    await tester.tap(find.text('Konekte'));
    await tester.pumpAndSettle();

    final submit = find.widgetWithText(FilledButton, 'Konekte');
    await tester.enterText(find.byType(TextFormField).at(0), 'marie@mail.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-password');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Imèl oswa modpas pa kòrèk'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), 'abcdefgh');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(state.isLoggedIn, isTrue);
    expect(find.text('Rad pou tout peyi a!'), findsOneWidget);
  });
}
