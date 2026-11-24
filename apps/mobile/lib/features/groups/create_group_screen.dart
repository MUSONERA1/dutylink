import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/app_localizations.dart';
import 'group_widgets.dart';
import 'groups_api.dart';

/// Time zones offered when creating a group (default Africa/Kigali).
const groupTimezones = <String>[
  'Africa/Kigali',
  'Africa/Nairobi',
  'Africa/Kampala',
  'Africa/Dar_es_Salaam',
  'Africa/Bujumbura',
  'Africa/Kinshasa',
  'Africa/Addis_Ababa',
  'Africa/Lagos',
  'Africa/Johannesburg',
  'Africa/Cairo',
  'UTC',
  'Europe/Paris',
  'Europe/London',
  'America/New_York',
];

class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  String _timezone = groupTimezones.first;
  Uint8List? _photo;
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 768,
      maxHeight: 768,
      imageQuality: 80,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) setState(() => _photo = bytes);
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
    final api = ref.read(groupsApiProvider);
    try {
      final id = await api.createGroup(
        name: _name.text,
        description: _description.text,
        timezone: _timezone,
      );
      if (_photo != null) {
        try {
          await api.uploadGroupPhoto(id, _photo!);
        } catch (_) {
          // The group exists; the photo can be added again later.
        }
      }
      ref.invalidate(myGroupsProvider);
      if (mounted) context.pushReplacement('/groups/$id');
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
      appBar: AppBar(title: Text(l10n.createGroupTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 52,
                      backgroundImage: _photo == null
                          ? null
                          : MemoryImage(_photo!),
                      child: _photo == null
                          ? const Icon(Icons.groups, size: 48)
                          : null,
                    ),
                    IconButton.filled(
                      tooltip: l10n.groupAddPhoto,
                      onPressed: _pickPhoto,
                      icon: const Icon(Icons.photo_camera),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _name,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.groupName,
                  errorText: _nameError,
                ),
              ),
              const SizedBox(height: 8),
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
                  for (final tz in groupTimezones)
                    DropdownMenuItem(value: tz, child: Text(tz)),
                ],
                onChanged: (v) => setState(() => _timezone = v ?? _timezone),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _create,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.groupCreate),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
