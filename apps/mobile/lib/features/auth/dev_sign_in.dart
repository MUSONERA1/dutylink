import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import 'auth_messages.dart';
import 'auth_repository.dart';

/// Development shortcut: sign in with an email test user (created in the Supabase
/// dashboard) without an SMS code. Only shown in debug builds (see PhoneScreen);
/// release builds never include the button, so real users always use phone + code.
class DeveloperSignIn extends ConsumerStatefulWidget {
  const DeveloperSignIn({super.key});

  @override
  ConsumerState<DeveloperSignIn> createState() => _DeveloperSignInState();
}

class _DeveloperSignInState extends ConsumerState<DeveloperSignIn> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final l10n = AppLocalizations.of(context);
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = l10n.authInvalidLogin);
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .devSignIn(_email.text.trim(), _password.text);
      // On success the session stream changes and the router moves on.
    } catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        leading: const Icon(Icons.developer_mode),
        title: Text(l10n.devSignInTitle),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: l10n.devEmail,
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              labelText: l10n.devPassword,
              errorText: _error,
              errorMaxLines: 3,
            ),
            onSubmitted: (_) => _signIn(),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1B3168),
            ),
            onPressed: _busy ? null : _signIn,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.devSignIn),
          ),
        ],
      ),
    );
  }
}
