import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../auth/app_gate.dart';
import '../auth/auth_repository.dart';
import 'contacts_service.dart';

/// Last onboarding step: ask to read contacts (or skip).
class ContactsPermissionScreen extends ConsumerStatefulWidget {
  const ContactsPermissionScreen({super.key});

  @override
  ConsumerState<ContactsPermissionScreen> createState() =>
      _ContactsPermissionScreenState();
}

class _ContactsPermissionScreenState
    extends ConsumerState<ContactsPermissionScreen> {
  bool _busy = false;

  Future<void> _finish({required bool ask}) async {
    setState(() => _busy = true);
    try {
      if (ask) await ref.read(contactsServiceProvider).requestAccess();
    } finally {
      final uid = ref.read(authRepositoryProvider).currentSession?.user.id;
      if (uid != null) {
        await ref.read(onboardingStoreProvider).markContactsStepDone(uid);
        ref.invalidate(contactsStepDoneProvider);
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(Icons.contacts, size: 80, color: scheme.secondary),
              const SizedBox(height: 24),
              Text(
                l10n.contactsTitle,
                style: text.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.contactsBody,
                style: text.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              FilledButton(
                onPressed: _busy ? null : () => _finish(ask: true),
                child: Text(l10n.contactsAllow),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy ? null : () => _finish(ask: false),
                child: Text(l10n.contactsSkip),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
