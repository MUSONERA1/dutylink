import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'schedules_api.dart';
import 'schedules_models.dart';

/// Enter the code of a schedule shared by another group of the same community, see what it is,
/// and join with this group.
class JoinWithCodeScreen extends ConsumerStatefulWidget {
  const JoinWithCodeScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<JoinWithCodeScreen> createState() => _JoinWithCodeScreenState();
}

class _JoinWithCodeScreenState extends ConsumerState<JoinWithCodeScreen> {
  final _code = TextEditingController();
  JointPreview? _preview;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  String get _typed => _code.text.trim().toUpperCase();

  Future<void> _look() async {
    final l10n = AppLocalizations.of(context);
    if (_typed.length < 4) {
      setState(() => _error = l10n.joinCodeEnter);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _preview = null;
    });
    try {
      final p = await ref
          .read(schedulesApiProvider)
          .previewJoint(_typed, widget.groupId);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _preview = p;
        _error = p == null ? l10n.joinCodeNotFound : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showError(context, e);
    }
  }

  Future<void> _join() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final r = await ref
          .read(schedulesApiProvider)
          .joinJoint(_typed, widget.groupId);
      if (!mounted) return;
      ref.invalidate(schedulesProvider(widget.groupId));
      switch (r.status) {
        case 'NOT_FOUND':
          setState(() {
            _busy = false;
            _preview = null;
            _error = l10n.joinCodeNotFound;
          });
        case 'PENDING':
          setState(() => _busy = false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.joinCodePending)));
          context.pop();
        default:
          // JOINED or ALREADY: open the shared board.
          if (r.scheduleId != null) {
            context.pushReplacement(
              '/groups/${widget.groupId}/schedules/${r.scheduleId}',
            );
          } else {
            context.pop();
          }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final fmt = DateFormat.MMMd(locale);
    final p = _preview;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.joinCodeTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.joinCodeHelp),
          const SizedBox(height: 12),
          TextField(
            key: const Key('joint-code-field'),
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            maxLength: 8,
            decoration: InputDecoration(
              labelText: l10n.jointCode,
              hintText: 'MRT-4827',
              errorText: _error,
            ),
            onSubmitted: (_) => _look(),
          ),
          FilledButton(
            key: const Key('look-up-code'),
            onPressed: _busy ? null : _look,
            child: Text(l10n.joinCodeLookUp),
          ),
          if (p != null) ...[
            const SizedBox(height: 16),
            Card(
              key: const Key('joint-preview'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(l10n.jointHostedBy(p.hostGroup)),
                    Text(
                      '${fmt.format(p.startDate)} – ${fmt.format(p.endDate)}',
                    ),
                    const SizedBox(height: 8),
                    Text(l10n.joinCodePosts(p.posts.join(', '))),
                    Text(l10n.joinCodeGroups(p.groups.join(', '))),
                    Text(l10n.joinCodeSlots(p.slotCount)),
                    if (p.requireApproval) Text(l10n.joinCodeNeedsApproval),
                    if (p.alreadyJoined) Text(l10n.joinCodeAlready),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const Key('join-joint'),
                      onPressed: _busy ? null : _join,
                      child: Text(l10n.joinCodeJoin),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
