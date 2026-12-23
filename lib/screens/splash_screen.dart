import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import 'order_screen.dart';
import 'shell_screen.dart';
import 'welcome_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/images/hero.jpg'), context);
    if (_started) return;
    _started = true;
    _open(AppScope.of(context));
  }

  Future<void> _open(AppState state) async {
    // A slow network must not keep the shop closed.
    final connected = state.ready.timeout(
      const Duration(seconds: 4),
      onTimeout: () {},
    );
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    await connected;
    if (!mounted) return;
    final order = state.takeReturningOrder();
    final navigator = Navigator.of(context);
    navigator.pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => state.isLoggedIn || order != null
            ? const ShellScreen()
            : const WelcomeScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    // Back from MonCash: show whether the payment arrived.
    if (order != null) {
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => OrderScreen(order)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Brand.blue,
    body: Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: .92, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shopping_bag, size: 72, color: Colors.white),
            const SizedBox(height: 20),
            Text(
              'Polo_509 Market',
              style: displayStyle(context, 26, color: Colors.white),
            ),
            const SizedBox(height: 32),
            const SizedBox(
              width: 120,
              child: LinearProgressIndicator(
                minHeight: 3,
                color: Colors.white,
                backgroundColor: Colors.white24,
                semanticsLabel: 'Ap mache...',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
