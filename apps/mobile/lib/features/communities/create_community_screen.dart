import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'communities_api.dart';

class CreateCommunityScreen extends ConsumerStatefulWidget {
  const CreateCommunityScreen({super.key});

  @override
  ConsumerState<CreateCommunityScreen> createState() =>
      _CreateCommunityScreenState();
}

class _CreateCommunityScreenState extends ConsumerState<CreateCommunityScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = l10n.communityNameRequired);
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    try {
      final id = await ref
          .read(communitiesApiProvider)
          .createCommunity(name: _name.text, description: _description.text);
      ref.invalidate(myCommunitiesProvider);
      if (mounted) context.pushReplacement('/communities/$id');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.communityNew)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _name,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.communityName,
                  errorText: _nameError,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _description,
                maxLength: 500,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: l10n.communityDescription,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _create,
                child: Text(l10n.communityCreate),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
