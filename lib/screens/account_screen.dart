import 'package:flutter/material.dart';

import '../services/links.dart';
import '../services/shop_api.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'auth_screens.dart';
import 'order_screen.dart';
import 'welcome_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    try {
      await AppScope.of(context).logout();
    } on ApiException catch (error) {
      if (context.mounted) showMessage(context, error.message);
      return;
    }
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    void open(Widget screen) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));

    return Scaffold(
      appBar: AppBar(title: const Text('Kont')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: MaxWidth(
          width: 560,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.isLoggedIn)
                Text(
                  state.email!,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                )
              else ...[
                Text(
                  'Konekte pou jwenn favori ak kòmand ou sou tout telefòn ou.',
                  style: TextStyle(
                    fontSize: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => open(const LoginScreen()),
                  child: const Text('Konekte'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => open(const SignupScreen()),
                  child: const Text('Kreye kont'),
                ),
              ],
              const SizedBox(height: 32),
              const Text(
                'Kòmand mwen yo',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (state.orders.isEmpty)
                Text(
                  'Ou poko pase kòmand.',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                )
              else
                for (final order in state.orders)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(order.title),
                    subtitle: Text(
                      '${order.itemCount} atik. ${order.statusLabel}',
                    ),
                    onTap: () => open(OrderScreen(order)),
                    trailing: Text(
                      '\$${order.total}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              const SizedBox(height: 24),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.chat),
                title: const Text('Ekri nou sou WhatsApp'),
                subtitle: const Text(shopWhatsAppLabel),
                onTap: openWhatsApp,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mòd fènwa'),
                value: state.themeMode == ThemeMode.dark,
                onChanged: state.setDarkMode,
              ),
              if (state.isLoggedIn) ...[
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  textColor: scheme.error,
                  iconColor: scheme.error,
                  leading: const Icon(Icons.logout),
                  title: const Text('Dekonekte'),
                  onTap: () => _logout(context),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
