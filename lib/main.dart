import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/products.dart';
import 'screens/splash_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadProducts();
  final store = await SharedPreferences.getInstance();
  runApp(AutoMarketApp(state: AppState(store: store)));
}

class AutoMarketApp extends StatelessWidget {
  const AutoMarketApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: Builder(
      builder: (context) => MaterialApp(
        title: 'Polo_509 Market',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: AppScope.of(context).themeMode,
        home: const SplashScreen(),
      ),
    ),
  );
}
