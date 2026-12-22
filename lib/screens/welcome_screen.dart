import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/common.dart';
import 'auth_screens.dart';
import 'shell_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final actions = Padding(
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Polo_509 Market', style: displayStyle(context, 30)),
          const SizedBox(height: 10),
          Text(
            'Rad orijinal epi resan pou tout moun!',
            style: TextStyle(
              fontSize: 17,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
          FilledButton(
            // Replaces this page, so the shop is always the first route.
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const ShellScreen()),
            ),
            child: const Text('Lis pwodwi'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _open(context, const LoginScreen()),
            child: const Text('Konekte'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _open(context, const SignupScreen()),
            child: const Text('Kreye kont'),
          ),
        ],
      ),
    );

    const hero = Image(
      image: AssetImage('assets/images/hero.jpg'),
      fit: BoxFit.cover,
      alignment: Alignment(.56, .3),
      excludeFromSemantics: true,
    );

    return Scaffold(
      body:
          isWide(context)
              ? Row(
                children: [
                  const Expanded(
                    flex: 3,
                    child: SizedBox(height: double.infinity, child: hero),
                  ),
                  Expanded(
                    flex: 2,
                    child: Center(
                      child: SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: actions,
                        ),
                      ),
                    ),
                  ),
                ],
              )
              : LayoutBuilder(
                builder:
                    (_, box) => SingleChildScrollView(
                      child: Column(
                        children: [
                          SizedBox(
                            height: (box.maxHeight - 350).clamp(200, 640),
                            width: double.infinity,
                            child: hero,
                          ),
                          SafeArea(top: false, child: actions),
                        ],
                      ),
                    ),
              ),
    );
  }

  void _open(BuildContext context, Widget screen) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => screen));
}
