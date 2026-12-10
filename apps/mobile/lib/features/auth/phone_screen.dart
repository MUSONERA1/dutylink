import 'package:flutter/foundation.dart';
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
import 'dev_sign_in.dart';
import 'phone_utils.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key, this.reset = false});

  /// Forgotten password: the code opens the account, then a new password is set.
  final bool reset;

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _controller = TextEditingController();
  Country _country = rwanda;
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickCountry() async {
    final picked = await showCountryPicker(context);
    if (picked != null) setState(() => _country = picked);
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final e164 = toE164(_controller.text, country: _country.iso);
    if (e164 == null) {
      setState(() => _error = l10n.phoneInvalid);
      return;
    }
    setState(() {
      _error = null;
      _sending = true;
    });
    try {
      await ref.read(authRepositoryProvider).requestOtp(e164);
      if (mounted) {
        context.push(
          '/otp',
          extra: OtpArgs(e164, widget.reset ? OtpMode.reset : OtpMode.login),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Readable(
          maxWidth: Breakpoints.form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.reset ? l10n.authForgotTitle : l10n.phoneTitle,
                  style: text.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.reset ? l10n.authForgotBody : l10n.phoneBody,
                  style: text.bodyLarge,
                ),
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: _pickCountry,
                  child: Row(
                    children: [
                      Text(_country.flag, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 12),
                      Expanded(child: Text(_country.name)),
                      Text(_country.dialCode),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _controller,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumberNational],
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9 +()-]')),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.phoneNumber,
                    prefixText: '${_country.dialCode} ',
                    errorText: _error,
                    errorMaxLines: 3,
                  ),
                  onSubmitted: (_) => _send(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _sending ? null : _send,
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.phoneContinue),
                ),
                if (kDebugMode) ...[
                  const SizedBox(height: 32),
                  const DeveloperSignIn(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The list of countries to choose from (searchable).
Future<Country?> showCountryPicker(BuildContext context) =>
    showModalBottomSheet<Country>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _CountrySheet(),
    );

class _CountrySheet extends StatefulWidget {
  const _CountrySheet();

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final q = _query.trim().toLowerCase();
    final shown = countries
        .where(
          (c) => c.name.toLowerCase().contains(q) || c.dialCode.contains(q),
        )
        .toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  autofocus: false,
                  decoration: InputDecoration(
                    labelText: l10n.phoneSearchCountry,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (_, i) {
                    final c = shown[i];
                    return ListTile(
                      leading: Text(
                        c.flag,
                        style: const TextStyle(fontSize: 24),
                      ),
                      title: Text(c.name),
                      trailing: Text(c.dialCode),
                      onTap: () => Navigator.of(context).pop(c),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
