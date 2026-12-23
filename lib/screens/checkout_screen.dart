import 'package:flutter/material.dart';

import '../models/order.dart';
import '../services/links.dart';
import '../services/shop_api.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'order_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  PaymentMethod? _chosen;
  bool _checked = false;
  bool _sending = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // If the app opened without a connection, find out now what works.
    AppScope.of(context).connect();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  /// MonCash first when it works, unless the order is above its limit.
  PaymentMethod _payment(AppState state) {
    if (!state.features.moncash || !_fitsMonCash(state)) {
      return PaymentMethod.whatsapp;
    }
    return _chosen ?? PaymentMethod.moncash;
  }

  bool _fitsMonCash(AppState state) =>
      state.features.toHtg(state.cartTotal) <= state.features.maxHtg;

  Future<void> _submit() async {
    setState(() {
      // From now on, a corrected field loses its error at once.
      _checked = true;
      _error = null;
    });
    if (_sending || !_form.currentState!.validate()) return;
    setState(() => _sending = true);
    final state = AppScope.of(context);
    try {
      final order = await state.placeOrder(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
        payment: _payment(state),
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => OrderScreen(order)),
        (route) => route.isFirst,
      );
      if (order.status == OrderStatus.awaitingPayment && order.payUrl != null) {
        state.leaveToPay(order);
        await openLink(Uri.parse(order.payUrl!), sameTab: true);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _sending = false;
      });
    }
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Ranpli chan sa a' : null;

  String? _validatePhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    return digits.length >= 8 ? null : 'Mete yon nimewo ki gen 8 chif';
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final payment = _payment(state);
    return Scaffold(
      appBar: AppBar(title: const Text('Kòmand ou')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: MaxWidth(
            width: 520,
            child: Form(
              key: _form,
              autovalidateMode: _checked
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final line in state.cart)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${line.quantity} × ${line.product.name}, '
                              'gwosè ${line.size}',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text('\$${line.total}'),
                        ],
                      ),
                    ),
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '\$${state.cartTotal}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Non konplè'),
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    validator: _required,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phone,
                    decoration: const InputDecoration(
                      labelText: 'Nimewo telefòn',
                    ),
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    validator: _validatePhone,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _address,
                    decoration: const InputDecoration(
                      labelText: 'Adrès livrezon',
                    ),
                    minLines: 2,
                    maxLines: 4,
                    autofillHints: const [AutofillHints.fullStreetAddress],
                    validator: _required,
                  ),
                  const SizedBox(height: 20),
                  if (state.features.moncash)
                    RadioGroup<PaymentMethod>(
                      groupValue: payment,
                      onChanged: (value) => setState(() => _chosen = value),
                      child: Column(
                        children: [
                          RadioListTile(
                            contentPadding: EdgeInsets.zero,
                            value: PaymentMethod.moncash,
                            enabled: _fitsMonCash(state),
                            title: const Text('MonCash'),
                            subtitle: Text(
                              _fitsMonCash(state)
                                  ? 'Peye '
                                        '${state.features.toHtg(state.cartTotal)} '
                                        'goud kounye a'
                                  : 'Pa ka pase ${state.features.maxHtg} goud',
                            ),
                          ),
                          const RadioListTile(
                            contentPadding: EdgeInsets.zero,
                            value: PaymentMethod.whatsapp,
                            title: Text('WhatsApp'),
                            subtitle: Text(
                              'Nou ranje peman ak livrezon avèk ou',
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      'Nou ranje peman ak livrezon avèk ou sou WhatsApp.',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  const SizedBox(height: 20),
                  if (_error != null) ...[
                    ErrorText(_error!),
                    const SizedBox(height: 16),
                  ],
                  FilledButton(
                    onPressed: state.cart.isEmpty || _sending ? null : _submit,
                    child: Text(
                      _sending
                          ? 'N ap voye l...'
                          : payment == PaymentMethod.moncash
                          ? 'Kontinye sou MonCash'
                          : 'Konfime kòmand',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
