import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import 'auth_messages.dart';
import 'auth_repository.dart';
import 'countries.dart';
import 'otp_screen.dart';
import 'phone_screen.dart' show showCountryPicker;
import 'phone_utils.dart';

/// The country and the phone number, as on the code sign-in page.
class PhoneNumberField extends StatelessWidget {
  const PhoneNumberField({
    super.key,
    required this.country,
    required this.onCountry,
    required this.controller,
    this.error,
    this.fieldKey,
  });

  final Country country;
  final ValueChanged<Country> onCountry;
  final TextEditingController controller;
  final String? error;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(
          onPressed: () async {
            final picked = await showCountryPicker(context);
            if (picked != null) onCountry(picked);
          },
          child: Row(
            children: [
              Text(country.flag, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 12),
              Expanded(child: Text(country.name)),
              Text(country.dialCode),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: fieldKey,
          controller: controller,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9 +()-]')),
          ],
          decoration: InputDecoration(
            labelText: l10n.phoneNumber,
            prefixText: '${country.dialCode} ',
            errorText: error,
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }
}

/// A password box with an eye to show what was typed.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.error,
    this.newPassword = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? error;
  final bool newPassword;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextField(
      controller: widget.controller,
      obscureText: _hidden,
      enableSuggestions: false,
      autocorrect: false,
      autofillHints: [
        widget.newPassword ? AutofillHints.newPassword : AutofillHints.password,
      ],
      onSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: widget.error,
        errorMaxLines: 3,
        suffixIcon: IconButton(
          tooltip: l10n.authShowPassword,
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
    );
  }
}

/// The frame of the account pages: a title, a line of explanation, the fields.
class _AccountPage extends StatelessWidget {
  const _AccountPage({
    required this.title,
    required this.body,
    required this.children,
  });

  final String title;
  final String body;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Readable(
          maxWidth: Breakpoints.form,
          child: AutofillGroup(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset('assets/images/logo_mark.png', height: 56),
                  const SizedBox(height: 16),
                  Text(title, style: text.headlineMedium),
                  const SizedBox(height: 8),
                  Text(body, style: text.bodyLarge),
                  const SizedBox(height: 24),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _busyLabel(bool busy, String label) => busy
    ? const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      )
    : Text(label);

/// Creating an account: full names, phone number and a password. A code sent to the number proves
/// it is the person's; the account opens after the code, with the names already saved.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  Country _country = rwanda;
  String? _nameError, _phoneError, _passwordError, _confirmError, _error;
  bool _alreadyRegistered = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final e164 = toE164(_phone.text, country: _country.iso);
    setState(() {
      _nameError = name.length < 2 ? l10n.registerNameRequired : null;
      _phoneError = e164 == null ? l10n.phoneInvalid : null;
      _passwordError = _password.text.length < minPasswordLength
          ? l10n.authPasswordShort(minPasswordLength)
          : null;
      _confirmError = _confirm.text != _password.text
          ? l10n.authPasswordsDiffer
          : null;
      _error = null;
      _alreadyRegistered = false;
    });
    if (_nameError != null ||
        _phoneError != null ||
        _passwordError != null ||
        _confirmError != null) {
      return;
    }
    setState(() => _busy = true);
    try {
      ref.read(pendingFullNameProvider.notifier).state = name;
      await ref.read(authRepositoryProvider).signUp(e164!, _password.text);
      if (mounted) {
        context.push('/otp', extra: OtpArgs(e164, OtpMode.signup));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = authFailureMessage(l10n, e);
          _alreadyRegistered =
              e is AuthFailure && e.kind == AuthFailureKind.alreadyRegistered;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _AccountPage(
      title: l10n.registerTitle,
      body: l10n.registerBody,
      children: [
        TextField(
          key: const Key('register-name'),
          controller: _name,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          maxLength: 60,
          decoration: InputDecoration(
            labelText: l10n.registerName,
            errorText: _nameError,
          ),
        ),
        const SizedBox(height: 4),
        PhoneNumberField(
          fieldKey: const Key('register-phone'),
          country: _country,
          onCountry: (c) => setState(() => _country = c),
          controller: _phone,
          error: _phoneError,
        ),
        const SizedBox(height: 16),
        PasswordField(
          key: const Key('register-password'),
          controller: _password,
          label: l10n.authPassword,
          error: _passwordError,
          newPassword: true,
        ),
        const SizedBox(height: 16),
        PasswordField(
          key: const Key('register-confirm'),
          controller: _confirm,
          label: l10n.authPasswordConfirm,
          error: _confirmError,
          newPassword: true,
          onSubmitted: _submit,
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              key: const Key('register-error'),
              style: TextStyle(color: statusBad),
            ),
          ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('register-submit'),
          onPressed: _busy ? null : _submit,
          child: _busyLabel(_busy, l10n.registerSubmit),
        ),
        const SizedBox(height: 8),
        TextButton(
          key: const Key('register-to-login'),
          onPressed: () => context.go('/login'),
          child: Text(
            _alreadyRegistered ? l10n.loginSubmit : l10n.registerHaveAccount,
          ),
        ),
      ],
    );
  }
}

/// Logging in with the phone number and the password; a forgotten password goes through a code.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  Country _country = rwanda;
  String? _phoneError, _error;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final e164 = toE164(_phone.text, country: _country.iso);
    setState(() {
      _phoneError = e164 == null ? l10n.phoneInvalid : null;
      _error = _password.text.isEmpty ? l10n.authInvalidLogin : null;
    });
    if (_phoneError != null || _error != null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .signInWithPassword(e164!, _password.text);
      // The session starts; the router moves on.
    } catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _AccountPage(
      title: l10n.loginTitle,
      body: l10n.loginBody,
      children: [
        PhoneNumberField(
          fieldKey: const Key('login-phone'),
          country: _country,
          onCountry: (c) => setState(() => _country = c),
          controller: _phone,
          error: _phoneError,
        ),
        const SizedBox(height: 16),
        PasswordField(
          key: const Key('login-password'),
          controller: _password,
          label: l10n.authPassword,
          onSubmitted: _submit,
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              key: const Key('login-error'),
              style: TextStyle(color: statusBad),
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            key: const Key('login-forgot'),
            onPressed: () => context.push('/phone-reset'),
            child: Text(l10n.loginForgot),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          key: const Key('login-submit'),
          onPressed: _busy ? null : _submit,
          child: _busyLabel(_busy, l10n.loginSubmit),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('login-with-code'),
          onPressed: () => context.push('/phone'),
          child: Text(l10n.loginWithCode),
        ),
        TextButton(
          key: const Key('login-to-register'),
          onPressed: () => context.go('/register'),
          child: Text(l10n.loginNoAccount),
        ),
      ],
    );
  }
}

/// Choosing (or changing) the password: after a forgotten one, or from Settings.
class SetPasswordScreen extends ConsumerStatefulWidget {
  const SetPasswordScreen({super.key});

  @override
  ConsumerState<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends ConsumerState<SetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _passwordError, _confirmError, _error;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _passwordError = _password.text.length < minPasswordLength
          ? l10n.authPasswordShort(minPasswordLength)
          : null;
      _confirmError = _confirm.text != _password.text
          ? l10n.authPasswordsDiffer
          : null;
      _error = null;
    });
    if (_passwordError != null || _confirmError != null) return;
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).setPassword(_password.text);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.passwordSaved)));
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/chats');
      }
    } catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _AccountPage(
      title: l10n.setPasswordTitle,
      body: l10n.setPasswordBody,
      children: [
        PasswordField(
          key: const Key('new-password'),
          controller: _password,
          label: l10n.authPassword,
          error: _passwordError,
          newPassword: true,
        ),
        const SizedBox(height: 16),
        PasswordField(
          key: const Key('new-password-confirm'),
          controller: _confirm,
          label: l10n.authPasswordConfirm,
          error: _confirmError,
          newPassword: true,
          onSubmitted: _save,
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_error!, style: TextStyle(color: statusBad)),
          ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('set-password-save'),
          onPressed: _busy ? null : _save,
          child: _busyLabel(_busy, l10n.setPasswordSave),
        ),
      ],
    );
  }
}
