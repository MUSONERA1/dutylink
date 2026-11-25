import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import 'create_group_screen.dart';
import 'group_images.dart';
import 'group_widgets.dart';
import 'groups_api.dart';
import 'groups_models.dart';

/// Name, description, time zone and the scheduling rules of a group.
class GroupSettingsScreen extends ConsumerStatefulWidget {
  const GroupSettingsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupSettingsScreen> createState() =>
      _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends ConsumerState<GroupSettingsScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  String _timezone = groupTimezones.first;
  int _restHours = 8;
  int _maxPerDay = 1;
  int _maxPerWeek = 6;
  bool _adminsOnlyChat = false;
  bool _loaded = false;
  bool _saving = false;
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _load(GroupSettings s) {
    if (_loaded) return;
    _loaded = true;
    _name.text = s.name;
    _description.text = s.description ?? '';
    _timezone = s.timezone;
    _restHours = s.restHours;
    _maxPerDay = s.maxShiftsPerDay;
    _maxPerWeek = s.maxShiftsPerWeek;
    _adminsOnlyChat = s.adminsOnlyChat;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = l10n.groupNameRequired);
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(groupsApiProvider)
          .updateGroup(
            widget.groupId,
            name: _name.text,
            description: _description.text,
            timezone: _timezone,
            settings: {
              'restHours': _restHours,
              'maxShiftsPerDay': _maxPerDay,
              'maxShiftsPerWeek': _maxPerWeek,
              'adminsOnlyChat': _adminsOnlyChat,
            },
          );
      ref.invalidate(myGroupsProvider);
      ref.invalidate(groupSettingsProvider(widget.groupId));
      messenger.showSnackBar(SnackBar(content: Text(l10n.settingsSaved)));
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _stepper({
    required String label,
    required int value,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('$value', style: Theme.of(context).textTheme.titleMedium),
          IconButton(
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(groupSettingsProvider(widget.groupId));
    settings.whenData(_load);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsGroupTitle)),
      body: !_loaded
          ? (settings.hasError
                ? Center(child: Text(groupErrorMessage(l10n, settings.error!)))
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                ListTile(
                  key: const Key('change-photo'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.account_circle_outlined),
                  title: Text(l10n.groupChangePhoto),
                  onTap: () =>
                      pickAndUploadGroupPhoto(context, ref, widget.groupId),
                ),
                ListTile(
                  key: const Key('change-banner'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.panorama_outlined),
                  title: Text(l10n.groupChangeBanner),
                  onTap: () =>
                      pickAndUploadGroupBanner(context, ref, widget.groupId),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _name,
                  maxLength: 60,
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
                  initialValue: _timezone,
                  decoration: InputDecoration(labelText: l10n.groupTimezone),
                  items: [
                    for (final tz in {...groupTimezones, _timezone})
                      DropdownMenuItem(value: tz, child: Text(tz)),
                  ],
                  onChanged: (v) => setState(() => _timezone = v ?? _timezone),
                ),
                const SizedBox(height: 16),
                _stepper(
                  label: l10n.settingsRestHours,
                  value: _restHours,
                  min: 0,
                  max: 24,
                  onChanged: (v) => setState(() => _restHours = v),
                ),
                _stepper(
                  label: l10n.settingsMaxPerDay,
                  value: _maxPerDay,
                  min: 1,
                  max: 10,
                  onChanged: (v) => setState(() => _maxPerDay = v),
                ),
                _stepper(
                  label: l10n.settingsMaxPerWeek,
                  value: _maxPerWeek,
                  min: 1,
                  max: 21,
                  onChanged: (v) => setState(() => _maxPerWeek = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.settingsAdminsOnlyChat),
                  value: _adminsOnlyChat,
                  onChanged: (v) => setState(() => _adminsOnlyChat = v),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(l10n.settingsSave),
                ),
              ],
            ),
    );
  }
}
