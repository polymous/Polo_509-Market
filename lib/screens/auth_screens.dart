import 'package:flutter/material.dart';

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
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    if (AppScope.of(context).login(_email.text, _password.text)) {
      _openShop(context);
    } else {
      setState(() => _error = 'Imèl oswa modpas pa kòrèk');
    }
  }

  @override
  Widget build(BuildContext context) => _AuthLayout(
    title: 'Koneksyon',
    formKey: _form,
    error: _error,
    fields: [
      _EmailField(_email),
      _PasswordField(
        controller: _password,
        label: 'Modpas',
        validator: _validatePassword,
        onSubmitted: _submit,
      ),
    ],
    submitLabel: 'Konekte',
    onSubmit: _submit,
    switchLabel: 'Kreye kont',
    onSwitch:
        () => Navigator.of(context).pushReplacement(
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
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    if (AppScope.of(context).signup(_email.text, _password.text)) {
      _openShop(context);
    } else {
      setState(() => _error = 'Imèl sa a deja egziste');
    }
  }

  @override
  Widget build(BuildContext context) => _AuthLayout(
    title: 'Enskripsyon',
    formKey: _form,
    error: _error,
    fields: [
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
        onSubmitted: _submit,
      ),
    ],
    submitLabel: 'Enskri',
    onSubmit: _submit,
    switchLabel: 'Mwen gen yon kont deja',
    onSwitch:
        () => Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        ),
  );
}

class _AuthLayout extends StatelessWidget {
  const _AuthLayout({
    required this.title,
    required this.formKey,
    required this.error,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
    required this.switchLabel,
    required this.onSwitch,
  });

  final String title;
  final GlobalKey<FormState> formKey;
  final String? error;
  final List<Widget> fields;
  final String submitLabel;
  final VoidCallback onSubmit;
  final String switchLabel;
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: MaxWidth(
          width: 420,
          child: AutofillGroup(
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final field in fields) ...[
                    field,
                    const SizedBox(height: 16),
                  ],
                  if (error != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  FilledButton(onPressed: onSubmit, child: Text(submitLabel)),
                  const SizedBox(height: 8),
                  TextButton(onPressed: onSwitch, child: Text(switchLabel)),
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
    textInputAction:
        widget.onSubmitted == null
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
