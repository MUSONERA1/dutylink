import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import 'group_widgets.dart';
import 'groups_api.dart';
import 'groups_models.dart';

/// Join a group with an invite link (pasted, or opened from the QR / a link).
class JoinScreen extends ConsumerStatefulWidget {
  const JoinScreen({super.key, this.initialToken});

  final String? initialToken;

  @override
  ConsumerState<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends ConsumerState<JoinScreen> {
  late final TextEditingController _input = TextEditingController(
    text: widget.initialToken == null
        ? ''
        : inviteLinkFor(widget.initialToken!),
  );
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final token = parseInviteToken(_input.text);
    if (token == null) {
      setState(() => _error = l10n.joinInvalid);
      return;
    }
    setState(() {
      _error = null;
      _sending = true;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(groupsApiProvider).joinViaLink(token);
      messenger.showSnackBar(SnackBar(content: Text(l10n.joinSent)));
      if (mounted) context.go('/chats');
    } catch (e) {
      if (mounted) {
        setState(() => _error = groupErrorMessage(l10n, e));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.joinTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.joinBody, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 16),
              TextField(
                controller: _input,
                decoration: InputDecoration(
                  labelText: l10n.joinField,
                  errorText: _error,
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _sending ? null : _send,
                child: Text(l10n.joinSend),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
