import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';

import '../../l10n/app_localizations.dart';
import '../groups/create_group_screen.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import 'communities_api.dart';
import 'person_picker.dart';

/// Create a group inside the community and choose who administers it.
/// The chosen person is asked to accept; until then the community admin runs it.
class AddCommunityGroupScreen extends ConsumerStatefulWidget {
  const AddCommunityGroupScreen({super.key, required this.communityId});

  final String communityId;

  @override
  ConsumerState<AddCommunityGroupScreen> createState() =>
      _AddCommunityGroupScreenState();
}

class _AddCommunityGroupScreenState
    extends ConsumerState<AddCommunityGroupScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  String _timezone = groupTimezones.first;
  PickedPerson? _admin; // null = me
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final person = await pickPerson(context, communityId: widget.communityId);
    if (person != null && mounted) setState(() => _admin = person);
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = l10n.groupNameRequired);
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    try {
      await ref
          .read(communitiesApiProvider)
          .createGroup(
            widget.communityId,
            name: _name.text,
            description: _description.text,
            timezone: _timezone,
            adminUserId: _admin?.id,
          );
      ref.invalidate(communityGroupsProvider(widget.communityId));
      ref.invalidate(communityProvider(widget.communityId));
      ref.invalidate(myGroupsProvider);
      if (mounted) context.pop();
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
      appBar: AppBar(title: Text(l10n.addGroupTitle)),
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
                  labelText: l10n.groupName,
                  errorText: _nameError,
                ),
              ),
              TextField(
                controller: _description,
                maxLength: 500,
                maxLines: 3,
                decoration: InputDecoration(labelText: l10n.groupDescription),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _timezone,
                decoration: InputDecoration(labelText: l10n.groupTimezone),
                items: [
                  for (final tz in groupTimezones)
                    DropdownMenuItem(value: tz, child: Text(tz)),
                ],
                onChanged: (v) => setState(() => _timezone = v ?? _timezone),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.addGroupAdmin,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.admin_panel_settings_outlined),
                  title: Text(_admin?.name ?? l10n.addGroupAdminSelf),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _choose,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.addGroupAdminNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: compactButton,
                onPressed: _saving ? null : _create,
                child: Text(l10n.groupCreate),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
