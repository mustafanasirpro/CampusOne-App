import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../database_helper.dart';
import '../firebase_backend.dart';
import '../theme.dart';
import 'campus_online_screen.dart';

class LoginScreen extends StatefulWidget {
  final ValueChanged<Map<String, Object?>> onLogin;
  const LoginScreen({super.key, required this.onLogin});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool registerMode = false;
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final account = await DatabaseHelper.instance.authenticate(
        email.text,
        password.text,
        name: registerMode ? name.text : null,
      );
      if (!mounted) {
        return;
      }
      if (account == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Incorrect email or password')),
        );
      } else {
        widget.onLogin(account);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(registerMode
              ? 'Cannot register. Email may already be used.'
              : 'Could not sign in. Please try again.'),
        ));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> resetPassword() async {
    final address = email.text.trim();
    if (!address.contains('@')) {
      showMessage('Enter your email address first.');
      return;
    }
    setState(() => busy = true);
    const sent = 'If an account exists, check your email for a reset link.';
    try {
      await FirebaseBackend.auth.sendPasswordResetEmail(email: address);
      showMessage(sent);
    } on FirebaseAuthException catch (error) {
      showMessage(error.code == 'user-not-found'
          ? sent
          : 'Could not request a password reset. Try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> openDemo() async {
    setState(() => busy = true);
    try {
      final account = await DatabaseHelper.instance.startDemo();
      if (mounted) widget.onLogin(account);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open demo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Image.asset('assets/logo.png',
                          height: 100,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.school, size: 70, color: wine)),
                    ),
                    const SizedBox(height: 16),
                    const Text('CampusOne',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 32,
                            color: wine,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'serif')),
                    const SizedBox(height: 4),
                    const Text('Your student campus companion',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 32),
                    Text(registerMode ? 'Create an account' : 'Welcome back',
                        style: const TextStyle(
                            fontSize: 23, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 20),
                    if (registerMode) ...[
                      TextFormField(
                        controller: name,
                        decoration:
                            const InputDecoration(labelText: 'Full name'),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                                ? 'Enter your name'
                                : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: (value) =>
                          (value == null || !value.trim().contains('@'))
                              ? 'Enter a valid email'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: password,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password'),
                      validator: (value) => (value == null || value.length < 6)
                          ? 'Use at least 6 characters'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: busy ? null : submit,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Text(busy
                            ? 'Please wait...'
                            : (registerMode ? 'Sign up' : 'Log in')),
                      ),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                                registerMode = !registerMode;
                              }),
                      child: Text(registerMode
                          ? 'Already registered? Log in'
                          : 'New student? Create account'),
                    ),
                    if (FirebaseBackend.enabled && !registerMode)
                      TextButton(
                        onPressed: busy ? null : resetPassword,
                        child: const Text('Forgot password?'),
                      ),
                    const SizedBox(height: 12),
                    if (!FirebaseBackend.enabled) ...[
                      const Divider(),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: busy ? null : openDemo,
                        icon: const Icon(Icons.play_circle_outline),
                        label:
                            const Text('Try working demo — no signup needed'),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                          'Demo has questions, lost items, notes and events.\n'
                          'All actions save to your local database.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: olive)),
                      const SizedBox(height: 12),
                      const Text('Offline demo • Data is stored on this device',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: olive, fontSize: 12)),
                    ],
                    TextButton.icon(
                      onPressed: busy
                          ? null
                          : () => Navigator.push<void>(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const CampusOnlineScreen()),
                              ),
                      icon: const Icon(Icons.public),
                      label: const Text('Campus Workspace'),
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
