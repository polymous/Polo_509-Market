import 'dart:async';

import 'package:flutter/material.dart';

import '../models/order.dart';
import '../services/links.dart';
import '../services/shop_api.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Shows where an order stands. While it waits for MonCash, it keeps asking.
class OrderScreen extends StatefulWidget {
  const OrderScreen(this.order, {super.key});

  final Order order;

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> with WidgetsBindingObserver {
  static const _interval = Duration(seconds: 5);
  static const _maxChecks = 36; // Three minutes.

  late Order _order = widget.order;
  Timer? _timer;
  int _checks = 0;
  bool _checking = false;

  bool get _waiting => _order.status == OrderStatus.awaitingPayment;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!_waiting) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    _timer = Timer.periodic(_interval, (timer) {
      if (!_waiting || ++_checks > _maxChecks) return timer.cancel();
      _check();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waiting) _check();
  }

  Future<void> _check({bool tellResult = false}) async {
    if (_checking || !mounted) return;
    _checking = true;
    String? message;
    try {
      final order = await AppScope.of(context).refreshOrder(_order);
      if (mounted) setState(() => _order = order);
      if (_waiting) message = 'MonCash poko konfime peman an.';
    } on ApiException catch (error) {
      message = error.message;
    } finally {
      _checking = false;
    }
    if (tellResult && message != null && mounted) showMessage(context, message);
  }

  Future<void> _pay() async {
    AppScope.of(context).leaveToPay(_order);
    await openLink(Uri.parse(_order.payUrl!), sameTab: true);
  }

  void _send() => openWhatsApp(orderMessage(_order));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final amount = _order.totalHtg == null
        ? '\$${_order.total}'
        : '\$${_order.total} (${_order.totalHtg} goud)';
    final (icon, title, message) = switch (_order.status) {
      OrderStatus.paid => (
        Icons.check_circle,
        'Mèsi, ${_order.name}!',
        'Nou resevwa peman ou. N ap kontakte w pou livrezon an.',
      ),
      OrderStatus.received when _order.notified => (
        Icons.check_circle,
        'Mèsi, ${_order.name}!',
        'Nou resevwa kòmand ou. N ap kontakte w pou peman ak livrezon.',
      ),
      OrderStatus.received => (
        Icons.chat,
        'Yon dènye etap, ${_order.name}',
        'Voye kòmand lan ban nou sou WhatsApp. N ap ranje peman ak livrezon '
            'avèk ou.',
      ),
      OrderStatus.awaitingPayment => (
        Icons.schedule,
        'N ap tann peman ou',
        'Fini peye sou paj MonCash la. Paj sa a ap chanje poukont li lè '
            'peman an konfime.',
      ),
      OrderStatus.paymentFailed => (
        Icons.error_outline,
        'Peman an pa pase',
        'MonCash pa konfime peman an. Atik yo toujou nan panye ou, ou ka '
            'eseye ankò.',
      ),
    };

    final sendFirst = _order.status == OrderStatus.received && !_order.notified;
    void leave() => Navigator.of(context).popUntil((r) => r.isFirst);

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Icon(
                    icon,
                    size: 56,
                    color: _order.status == OrderStatus.paymentFailed
                        ? scheme.error
                        : scheme.primary,
                  ),
                ),
                const SizedBox(height: 20),
                Semantics(
                  liveRegion: true,
                  child: Text(title, style: displayStyle(context, 28)),
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  '${_order.title}: ${_order.itemCount} atik',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  amount,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 28),
                if (_waiting) ...[
                  if (_order.payUrl != null) ...[
                    FilledButton(
                      onPressed: _pay,
                      child: const Text('Peye ak MonCash'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton(
                    onPressed: () => _check(tellResult: true),
                    child: const Text('Mwen fin peye, verifye'),
                  ),
                ] else if (sendFirst)
                  FilledButton.icon(
                    onPressed: _send,
                    icon: const Icon(Icons.chat),
                    label: const Text('Voye l sou WhatsApp'),
                  )
                else
                  FilledButton(
                    onPressed: leave,
                    child: const Text('Tounen nan boutik la'),
                  ),
                const SizedBox(height: 12),
                if (sendFirst || _waiting)
                  TextButton(
                    onPressed: leave,
                    child: const Text('Tounen nan boutik la'),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _send,
                    icon: const Icon(Icons.chat),
                    label: const Text('Ekri nou sou WhatsApp'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
