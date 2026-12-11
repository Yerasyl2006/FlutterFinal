import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/api/error_message.dart';
import '../../../core/env.dart';
import 'auth_notifier.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(),
      _password = TextEditingController(),
      _name = TextEditingController();
  bool _register = false, _hidden = true;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await context.read<AuthNotifier>().submit(
      _email.text.trim(),
      _password.text,
      name: _register ? _name.text.trim() : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder:
              (context, constraints) => Row(
                children: [
                  if (constraints.maxWidth >= 800) Expanded(child: _brand()),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 430),
                          child: _formContent(auth),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
        ),
      ),
    );
  }

  Widget _brand() => Container(
    margin: const EdgeInsets.all(24),
    padding: const EdgeInsets.all(48),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(36),
      gradient: const LinearGradient(
        colors: [Color(0xFF6840E8), Color(0xFF202650)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: const SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 64, color: Color(0xFFDDF3F5)),
          SizedBox(height: 40),
          Text(
            'Good things\nstart with\na first step.',
            style: TextStyle(
              fontSize: 52,
              height: 1.05,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 24),
          Text(
            'Find your people. Create your next opportunity.',
            style: TextStyle(color: Colors.white70, fontSize: 18),
          ),
        ],
      ),
    ),
  );
  Widget _formContent(AuthNotifier auth) => Form(
    key: _form,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF6840E8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.north_east_rounded, color: Colors.white),
            ),
            const SizedBox(width: 12),
            const Text(
              'qadam',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 40),
        Text(
          _register ? 'Your next chapter.' : 'Welcome back.',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 10),
        Text(
          _register
              ? 'Meet the community. Make things happen.'
              : 'The right people. The right place. Your next step.',
          style: const TextStyle(color: Color(0xFF7B8AA0), height: 1.5),
        ),
        const SizedBox(height: 32),
        if (_register) ...[
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Full name'),
            textInputAction: TextInputAction.next,
            validator:
                (s) => (s?.trim().isEmpty ?? true) ? 'Enter your name.' : null,
          ),
          const SizedBox(height: 16),
        ],
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Email address',
            prefixIcon: Icon(Icons.alternate_email_rounded),
          ),
          validator:
              (s) =>
                  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s ?? '')
                      ? null
                      : 'Enter a valid email.',
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _password,
          obscureText: _hidden,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              tooltip: 'Show or hide password',
              onPressed: () => setState(() => _hidden = !_hidden),
              icon: Icon(
                _hidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),
          ),
          validator:
              (s) =>
                  (s?.length ?? 0) >= 8 ? null : 'Use at least 8 characters.',
        ),
        const SizedBox(height: 20),
        if (auth.error case final error?)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              errorMessage(error),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        FilledButton(
          onPressed: auth.busy ? null : _submit,
          child:
              auth.busy
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : Text(_register ? 'Create account' : 'Let’s go'),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed:
              auth.busy ? null : () => setState(() => _register = !_register),
          child: Text(
            _register
                ? 'Already a member? Sign in'
                : 'New here? Create an account',
          ),
        ),
        if (Env.useFakes) ...[
          const Divider(height: 30),
          const Text(
            'OFFLINE DEMO',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 2,
              color: Color(0xFF7B8AA0),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              for (final role in ['organizer', 'student'])
                OutlinedButton(
                  onPressed:
                      auth.busy
                          ? null
                          : () {
                            _email.text = '$role@qadam.demo';
                            _password.text = 'Qadam2026!';
                            setState(() => _register = false);
                          },
                  child: Text('Use $role'),
                ),
            ],
          ),
        ],
      ],
    ),
  );
}
