import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/supabase_providers.dart';
import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import 'avatar_view.dart';
import 'profile.dart';
import '../auth/auth_repository.dart';

/// Profile step of registration (FR-2), also used to edit the profile later.
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key, this.editing = false});

  final bool editing;

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _name = TextEditingController();
  final _about = TextEditingController();
  final _username = TextEditingController();
  String? _usernameError;
  Uint8List? _newPhoto;
  String? _nameError;
  bool _saving = false;
  bool _prefilled = false;

  /// The full names typed when the account was created are saved at once, so they are not asked
  /// twice.
  bool _usedPending = false;

  @override
  void dispose() {
    _name.dispose();
    _about.dispose();
    _username.dispose();
    super.dispose();
  }

  void _prefill(Profile? p) {
    if (_prefilled || p == null) return;
    _prefilled = true;
    _name.text = p.displayName;
    _about.text = p.about ?? '';
    _username.text = p.username ?? '';
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) setState(() => _newPhoto = bytes);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = l10n.profileNameRequired);
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    final repo = ref.read(profileRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_newPhoto != null) await repo.uploadAvatar(_newPhoto!);
      await repo.save(displayName: _name.text, about: _about.text);
      // The user name has its own checks (format, nobody else has it).
      try {
        await ref
            .read(supabaseClientProvider)
            .rpc('set_username', params: {'p_username': _username.text});
        _usernameError = null;
      } on PostgrestException catch (e) {
        if (e.code == 'P0001' || e.code == '22023') {
          setState(() => _usernameError = e.message);
          return;
        }
        rethrow;
      }
      ref.invalidate(profileProvider);
      if (widget.editing) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.profileSaved)));
        if (mounted) context.pop();
      }
      // During registration the gate notices the complete profile and moves on.
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.authGeneric)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final profile = ref.watch(profileProvider).valueOrNull;
    _prefill(profile);
    final pending = ref.watch(pendingFullNameProvider);
    if (!widget.editing &&
        !_usedPending &&
        pending != null &&
        profile != null &&
        profile.displayName.trim().isEmpty) {
      _usedPending = true;
      _name.text = pending;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _save();
        ref.read(pendingFullNameProvider.notifier).state = null;
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: widget.editing ? Text(l10n.profileEditTitle) : null,
      ),
      body: SafeArea(
        child: Readable(
          maxWidth: Breakpoints.form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.editing) ...[
                  Text(l10n.profileTitle, style: text.headlineMedium),
                  const SizedBox(height: 24),
                ],
                Center(
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      if (_newPhoto != null)
                        CircleAvatar(
                          radius: 52,
                          backgroundImage: MemoryImage(_newPhoto!),
                        )
                      else
                        AvatarView(
                          name: _name.text,
                          photoPath: profile?.photoPath,
                          radius: 52,
                        ),
                      IconButton.filled(
                        tooltip:
                            (_newPhoto != null || profile?.photoPath != null)
                            ? l10n.profileChangePhoto
                            : l10n.profileAddPhoto,
                        onPressed: _pickPhoto,
                        icon: const Icon(Icons.photo_camera),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 60,
                  decoration: InputDecoration(
                    labelText: l10n.profileName,
                    errorText: _nameError,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('username'),
                  controller: _username,
                  maxLength: 24,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: l10n.profileUsername,
                    helperText: l10n.profileUsernameHelp,
                    helperMaxLines: 2,
                    prefixText: '@',
                    errorText: _usernameError,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _about,
                  maxLength: 200,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: l10n.profileAbout),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          widget.editing
                              ? l10n.profileSaveEdit
                              : l10n.profileSave,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
