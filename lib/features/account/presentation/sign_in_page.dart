import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/navigation/kapson_route.dart';
import '../../../shop/bloc/session_bloc.dart';
import '../../../theme/kapson_theme.dart';

InputDecoration _field(BuildContext context, String label, IconData icon) {
  final palette = context.kapson;
  final border = OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: palette.line));
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: palette.stone,
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(borderSide: BorderSide(color: palette.ink, width: 1.4)),
  );
}

ButtonStyle _primary() => FilledButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)));

class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({required this.title, required this.kicker, required this.children});

  final String title;
  final String kicker;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        children: [
          Text(kicker, style: text.labelSmall),
          const SizedBox(height: 6),
          Text(title, style: text.headlineMedium),
          const SizedBox(height: 24),
          ...children,
        ],
      ),
    );
  }
}

class SignInPage extends StatefulWidget {
  const SignInPage({super.key, this.reason});

  final String? reason;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidden = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<SessionBloc>().state;
    final palette = context.kapson;
    return BlocListener<SessionBloc, SessionState>(
      listenWhen: (previous, next) => !previous.signedIn && next.signedIn,
      listener: (context, _) => Navigator.of(context).maybePop(),
      child: _AuthScaffold(
        kicker: 'KAPSON.COM ACCOUNT',
        title: 'Welcome back',
        children: [
          if (widget.reason != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: palette.studio, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [Icon(Icons.info_outline, color: palette.gold), const SizedBox(width: 10), Expanded(child: Text(widget.reason!))]),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            key: const Key('signin-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: _field(context, 'Email or phone', Icons.alternate_email),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('signin-password'),
            controller: _password,
            obscureText: _hidden,
            autofillHints: const [AutofillHints.password],
            decoration: _field(context, 'Password', Icons.lock_outline).copyWith(
              suffixIcon: IconButton(
                tooltip: _hidden ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              ),
            ),
          ),
          if (account.message != null && !account.signedIn) ...[
            const SizedBox(height: 12),
            Text(account.message!, style: TextStyle(color: account.registered ? palette.gold : Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('signin-submit'),
            style: _primary(),
            onPressed: account.busy ? null : () => context.read<SessionBloc>().add(SessionSignInRequested(identifier: _email.text.trim(), password: _password.text)),
            child: Text(account.busy ? 'Signing in…' : 'Sign in'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.of(context).pushReplacement(kapsonSlide(RegisterPage(reason: widget.reason))),
            child: const Text('New to Kapson? Create an account'),
          ),
        ],
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.reason});

  final String? reason;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<SessionBloc>().state;
    return BlocListener<SessionBloc, SessionState>(
      listenWhen: (previous, next) => !previous.registered && next.registered,
      listener: (context, _) => Navigator.of(context).pushReplacement(kapsonSlide(SignInPage(reason: widget.reason ?? 'Account created. Sign in to continue.'))),
      child: _AuthScaffold(
        kicker: 'JOIN KAPSON',
        title: 'Create your account',
        children: [
          TextField(key: const Key('register-name'), controller: _name, textCapitalization: TextCapitalization.words, decoration: _field(context, 'Full name', Icons.person_outline)),
          const SizedBox(height: 12),
          TextField(key: const Key('register-email'), controller: _email, keyboardType: TextInputType.emailAddress, decoration: _field(context, 'Email', Icons.alternate_email)),
          const SizedBox(height: 12),
          TextField(key: const Key('register-phone'), controller: _phone, keyboardType: TextInputType.phone, decoration: _field(context, 'Phone', Icons.phone_outlined)),
          const SizedBox(height: 12),
          TextField(key: const Key('register-password'), controller: _password, obscureText: true, decoration: _field(context, 'Password (8+ characters)', Icons.lock_outline)),
          if (account.message != null && !account.registered) ...[
            const SizedBox(height: 12),
            Text(account.message!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('register-submit'),
            style: _primary(),
            onPressed: account.busy
                ? null
                : () => context.read<SessionBloc>().add(SessionRegisterRequested(
                      name: _name.text.trim(),
                      email: _email.text.trim(),
                      phone: _phone.text.trim(),
                      password: _password.text,
                    )),
            child: Text(account.busy ? 'Creating…' : 'Create account'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.of(context).pushReplacement(kapsonSlide(SignInPage(reason: widget.reason))),
            child: const Text('Already have an account? Sign in'),
          ),
        ],
      ),
    );
  }
}
