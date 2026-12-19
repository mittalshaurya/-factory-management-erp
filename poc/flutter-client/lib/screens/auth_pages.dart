import 'package:flutter/material.dart';

import '../app_localization.dart';

import '../auth/auth_controller.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({required this.auth, super.key});
  final AuthController auth;
  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _baseUrl;
  final TextEditingController _username = TextEditingController();
  final TextEditingController _password = TextEditingController();

  @override
  void initState() {
    super.initState();
    _baseUrl = TextEditingController(text: widget.auth.baseUrl);
  }

  @override
  void dispose() {
    _baseUrl.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await widget.auth.signIn(
      baseUrl: _baseUrl.text,
      username: _username.text,
      password: _password.text,
    );
    if (mounted && widget.auth.status != AuthStatus.signedOut) _password.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Align(alignment: Alignment.centerRight, child: LanguageMenuButton()),
                    Icon(Icons.factory_outlined, size: 48, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 12),
                    Text(tr(context, 'Factory ERP'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Text(tr(context, 'Employee & User Management · Client POC'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _baseUrl,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: tr(context, 'Factory API address'),
                        hintText: 'http://127.0.0.1:8080',
                        prefixIcon: Icon(Icons.dns_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter the factory API address.') : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _username,
                      textInputAction: TextInputAction.next,
                      autofillHints: const <String>[AutofillHints.username],
                      decoration: InputDecoration(labelText: tr(context, 'Username'), prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder()),
                      validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter your username.') : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      autofillHints: const <String>[AutofillHints.password],
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(labelText: tr(context, 'Password'), prefixIcon: Icon(Icons.lock_outline), border: OutlineInputBorder()),
                      validator: (value) => value == null || value.isEmpty ? tr(context, 'Enter your password.') : null,
                    ),
                    if (widget.auth.errorMessage != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(widget.auth.errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: widget.auth.busy ? null : _submit,
                      child: widget.auth.busy
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(tr(context, 'Sign in')),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Use HTTPS for a factory-network API address. Plain HTTP is accepted only for local development on this device.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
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
}

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({required this.auth, super.key});
  final AuthController auth;
  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await widget.auth.changePassword(currentPassword: _current.text, newPassword: _next.text);
    if (mounted && widget.auth.status == AuthStatus.authenticated) {
      _current.clear();
      _next.clear();
      _confirm.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Align(alignment: Alignment.centerRight, child: LanguageMenuButton()),
                    const Icon(Icons.password_outlined, size: 44),
                    const SizedBox(height: 12),
                    Text(tr(context, 'Change your password'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text(tr(context, 'Your account must use a new password before you can continue. Use at least 14 characters.'), textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _current,
                      obscureText: true,
                      decoration: InputDecoration(labelText: tr(context, 'Current password'), border: OutlineInputBorder()),
                      validator: (value) => value == null || value.isEmpty ? tr(context, 'Enter your current password.') : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _next,
                      obscureText: true,
                      decoration: InputDecoration(labelText: tr(context, 'New password'), border: OutlineInputBorder()),
                      validator: (value) => value == null || value.length < 14 ? tr(context, 'Use at least 14 characters.') : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirm,
                      obscureText: true,
                      decoration: InputDecoration(labelText: tr(context, 'Confirm new password'), border: OutlineInputBorder()),
                      validator: (value) => value != _next.text ? tr(context, 'The passwords do not match.') : null,
                    ),
                    if (widget.auth.errorMessage != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(widget.auth.errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: widget.auth.busy ? null : _submit,
                      child: widget.auth.busy
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(tr(context, 'Update password')),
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
}
