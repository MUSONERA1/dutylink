import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'communities_api.dart';
import 'communities_models.dart';
import 'community_images.dart';

class CommunitySettingsScreen extends ConsumerStatefulWidget {
  const CommunitySettingsScreen({super.key, required this.communityId});

  final String communityId;

  @override
  ConsumerState<CommunitySettingsScreen> createState() =>
      _CommunitySettingsScreenState();
}

class _CommunitySettingsScreenState
    extends ConsumerState<CommunitySettingsScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _loaded = false;
  bool _saving = false;
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _load(CommunitySummary c) {
    if (_loaded) return;
    _loaded = true;
    _name.text = c.name;
    _description.text = c.description ?? '';
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = l10n.communityNameRequired);
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(communitiesApiProvider)
          .updateCommunity(
            widget.communityId,
            name: _name.text,
            description: _description.text,
          );
      ref.invalidate(communityProvider(widget.communityId));
      ref.invalidate(myCommunitiesProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.communitySaved)));
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Archiving is final, so it lives here at the end of the settings, away from everyday actions.
  Future<void> _archive(String name) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.communityArchiveTitle(name),
      body: l10n.communityArchiveBody,
      confirmLabel: l10n.communityArchiveConfirm,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref
          .read(communitiesApiProvider)
          .archiveCommunity(widget.communityId);
      ref.invalidate(communityProvider(widget.communityId));
      ref.invalidate(myCommunitiesProvider);
      if (mounted) Navigator.of(context).maybePop();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final community = ref.watch(communityProvider(widget.communityId));
    community.whenData(_load);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.communitySettingsTitle)),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                TextField(
                  controller: _name,
                  maxLength: 60,
                  decoration: InputDecoration(
                    labelText: l10n.communityName,
                    errorText: _nameError,
                  ),
                ),
                TextField(
                  controller: _description,
                  maxLength: 500,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: l10n.communityDescription,
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  key: const Key('community-photo'),
                  contentPadding: EdgeInsets.zero,
                  leading: CommunityAvatar(
                    communityId: widget.communityId,
                    name: _name.text,
                  ),
                  title: Text(l10n.communityPhotoChange),
                  onTap: () => pickAndUploadCommunityImage(
                    context,
                    ref,
                    widget.communityId,
                    communityName: _name.text,
                    banner: false,
                  ),
                ),
                ListTile(
                  key: const Key('community-banner'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.panorama_outlined),
                  title: Text(l10n.communityBannerChange),
                  onTap: () => pickAndUploadCommunityImage(
                    context,
                    ref,
                    widget.communityId,
                    communityName: _name.text,
                    banner: true,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(l10n.settingsSave),
                ),
                const Divider(height: 40),
                ListTile(
                  key: const Key('archive-community'),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.archive_outlined,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    l10n.tileArchive,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  subtitle: Text(l10n.communityArchiveBody),
                  onTap: () => _archive(_name.text),
                ),
              ],
            ),
    );
  }
}
