import 'package:flutter/material.dart';

import '../services/shop_api.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'shell_screen.dart';

String? _validateEmail(String? value) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((value ?? '').trim())
    ? null
    : 'Imèl pa bon';

String? _validatePassword(String? value) =>
    (value ?? '').length >= 8 ? null : '8 karaktè minimòm';

void _openShop(BuildContext context) =>
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const ShellScreen()),
      (_) => false,
    );

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _AuthLayout(
    title: 'Koneksyon',
    fields: (submit) => [
      _EmailField(_email),
      _PasswordField(
        controller: _password,
        label: 'Modpas',
        validator: _validatePassword,
        onSubmitted: submit,
      ),
    ],
    submitLabel: 'Konekte',
    onSubmit: () =>
        AppScope.of(context).login(_email.text, _password.text),
    switchLabel: 'Kreye kont',
    onSwitch: () => Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const SignupScreen()),
    ),
  );
}

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _AuthLayout(
    title: 'Enskripsyon',
    fields: (submit) => [
      _EmailField(_email),
      _PasswordField(
        controller: _password,
        label: 'Modpas',
        validator: _validatePassword,
      ),
      _PasswordField(
        controller: _confirm,
        label: 'Konfime modpas',
        validator: (v) => v == _password.text ? null : 'Modpas yo pa menm',
        onSubmitted: submit,
      ),
    ],
    submitLabel: 'Enskri',
    onSubmit: () =>
        AppScope.of(context).signup(_email.text, _password.text),
    switchLabel: 'Mwen gen yon kont deja',
    onSwitch: () => Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    ),
  );
}

/// The form around both screens: checks the fields, sends them, shows errors.
class _AuthLayout extends StatefulWidget {
  const _AuthLayout({
    required this.title,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
    required this.switchLabel,
    required this.onSwitch,
  });

  final String title;
  final List<Widget> Function(VoidCallback submit) fields;
  final String submitLabel;

  /// Throws an [ApiException] when the server refuses.
  final Future<void> Function() onSubmit;
  final String switchLabel;
  final VoidCallback onSwitch;

  @override
  State<_AuthLayout> createState() => _AuthLayoutState();
}

class _AuthLayoutState extends State<_AuthLayout> {
  final _form = GlobalKey<FormState>();
  bool _checked = false;
  bool _sending = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      // From now on, a corrected field loses its error at once.
      _checked = true;
      _error = null;
    });
    if (_sending || !_form.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      await widget.onSubmit();
      if (mounted) _openShop(context);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _sending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: MaxWidth(
          width: 420,
          child: AutofillGroup(
            child: Form(
              key: _form,
              autovalidateMode: _checked
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final field in widget.fields(_submit)) ...[
                    field,
                    const SizedBox(height: 16),
                  ],
                  if (_error != null) ...[
                    ErrorText(_error!),
                    const SizedBox(height: 16),
                  ],
                  FilledButton(
                    onPressed: _sending ? null : _submit,
                    child: Text(_sending ? 'Tann...' : widget.submitLabel),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: widget.onSwitch,
                    child: Text(widget.switchLabel),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _EmailField extends StatelessWidget {
  const _EmailField(this.controller);

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.emailAddress,
    textInputAction: TextInputAction.next,
    autofillHints: const [AutofillHints.email],
    decoration: const InputDecoration(labelText: 'Imèl'),
    validator: _validateEmail,
  );
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.validator,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;
  final VoidCallback? onSubmitted;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: _hidden,
    autofillHints: const [AutofillHints.password],
    textInputAction: widget.onSubmitted == null
        ? TextInputAction.next
        : TextInputAction.done,
    onFieldSubmitted: (_) => widget.onSubmitted?.call(),
    decoration: InputDecoration(
      labelText: widget.label,
      suffixIcon: IconButton(
        tooltip: _hidden ? 'Montre modpas' : 'Kache modpas',
        icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    ),
    validator: widget.validator,
  );
}
