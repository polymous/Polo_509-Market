import 'package:flutter/material.dart';

import '../theme.dart';
import 'welcome_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const WelcomeScreen(),
          transitionsBuilder:
              (_, animation, _, child) =>
                  FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/images/hero.jpg'), context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Brand.blue,
    body: Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: .92, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder:
            (_, scale, child) => Transform.scale(scale: scale, child: child),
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
