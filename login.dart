import 'package:flutter/material.dart';
import '../app_state.dart';
import '../cloud_service.dart';
import '../widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _register = false, _busy = false, _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final pass = _pass.text;
    if (!email.contains('@') || !email.contains('.')) {
      snack(context, 'Please enter a valid email address.');
      return;
    }
    if (pass.length < 6) {
      snack(context, 'Password must be at least 6 characters.');
      return;
    }
    setState(() => _busy = true);
    try {
      if (_register) {
        final signedIn = await AuthService.register(email, pass);
        if (!signedIn) {
          if (!mounted) return;
          snack(context,
              'Account created. Open the confirmation email we sent, then sign in.');
          setState(() => _register = false);
          return;
        }
      } else {
        await AuthService.signIn(email, pass);
      }
      await appState.syncWithCloud();
      if (!mounted) return;
      snack(context,
          _register ? 'Account created. Cloud backup is on.' : 'Signed in. History synced.');
      Navigator.pop(context);
    } on CloudError catch (e) {
      if (mounted) snack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      snack(context, 'Enter your email first, then tap "Forgot password".');
      return;
    }
    try {
      await AuthService.resetPassword(email);
      if (mounted) snack(context, 'Password reset link sent to $email');
    } on CloudError catch (e) {
      if (mounted) snack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? Colors.white : kIndigo;
    return AuroraBackground(child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: fg,
        titleTextStyle:
            TextStyle(color: fg, fontSize: 19, fontWeight: FontWeight.w700),
        title: Text(_register ? 'Create account' : 'Sign in'),
      ),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Center(child: ScanLogo(size: 96)),
        const SizedBox(height: 20),
        Text(
          _register ? 'Create your account' : 'Welcome back',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Back up your translation history and use it on any device.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _pass,
          obscureText: _hide,
          autofillHints: const [AutofillHints.password],
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _hide = !_hide),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_register ? 'Create account' : 'Sign in'),
        ),
        TextButton(
          onPressed: _busy ? null : () => setState(() => _register = !_register),
          child: Text(_register
              ? 'Already have an account? Sign in'
              : 'New here? Create an account'),
        ),
        if (!_register)
          TextButton(
              onPressed: _busy ? null : _forgot,
              child: const Text('Forgot password?')),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue without account')),
      ]),
    ));
  }
}
