import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'communities_api.dart';

/// A group admin asks to bring the group into a community, using the community code.
class JoinCommunityScreen extends ConsumerStatefulWidget {
  const JoinCommunityScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<JoinCommunityScreen> createState() =>
      _JoinCommunityScreenState();
}

class _JoinCommunityScreenState extends ConsumerState<JoinCommunityScreen> {
  final _code = TextEditingController();
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final code = _code.text.trim();
    if (code.isEmpty) {
      setState(() => _error = l10n.joinInvalid);
      return;
    }
    setState(() {
      _error = null;
      _sending = true;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(communitiesApiProvider)
          .requestToJoin(widget.groupId, code);
      messenger.showSnackBar(SnackBar(content: Text(l10n.joinCommunitySent)));
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) setState(() => _error = groupErrorMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.joinCommunity)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.joinCommunityBody,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _code,
                decoration: InputDecoration(
                  labelText: l10n.joinCommunityField,
                  errorText: _error,
                  errorMaxLines: 3,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _sending ? null : _send,
                child: Text(l10n.joinCommunitySend),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
