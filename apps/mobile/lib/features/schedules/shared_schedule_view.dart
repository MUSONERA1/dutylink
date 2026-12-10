import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'schedules_models.dart';
import '../profile/avatar_view.dart';

enum SharedView { day, post, member }

/// How members read a shared schedule: by day, by post or by person, with their own duties
/// highlighted. No phone numbers; only names and ranks.
class SharedScheduleView extends StatefulWidget {
  const SharedScheduleView({
    super.key,
    required this.board,
    required this.myId,
    this.initial = SharedView.day,
  });

  final ScheduleBoard board;
  final String? myId;
  final SharedView initial;

  @override
  State<SharedScheduleView> createState() => _SharedScheduleViewState();
}

class _SharedScheduleViewState extends State<SharedScheduleView> {
  late SharedView _view = widget.initial;

  /// Which duty is showing; a schedule with several duties shows them one by one.
  int _duty = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final duties = widget.board.duties;
    final part = duties.isEmpty
        ? null
        : duties[_duty.clamp(0, duties.length - 1)];
    final shown = part == null || duties.length < 2
        ? widget.board
        : widget.board.withSlots(part.slots);
    final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
    return Column(
      children: [
        if (duties.length > 1 && part != null) ...[
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              children: [
                for (var i = 0; i < duties.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('duty-chip-${duties[i].name}'),
                      label: Text(duties[i].name),
                      selected: i == _duty,
                      onSelected: (_) => setState(() => _duty = i),
                    ),
                  ),
              ],
            ),
          ),
          // The title and the dates of the duty on show.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${part.name} · ${fmt.format(part.first)}${part.first == part.last ? '' : ' – ${fmt.format(part.last)}'}',
                key: const Key('duty-title'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<SharedView>(
            segments: [
              ButtonSegment(value: SharedView.day, label: Text(l10n.viewByDay)),
              ButtonSegment(
                value: SharedView.post,
                label: Text(l10n.viewByPost),
              ),
              ButtonSegment(
                value: SharedView.member,
                label: Text(l10n.viewByMember),
              ),
            ],
            selected: {_view},
            onSelectionChanged: (s) => setState(() => _view = s.first),
          ),
        ),
        Expanded(
          child: switch (_view) {
            SharedView.day => _ByDay(board: shown, myId: widget.myId),
            SharedView.post => _ByPost(board: shown, myId: widget.myId),
            SharedView.member => _ByMember(board: shown, myId: widget.myId),
          },
        ),
      ],
    );
  }
}

String _time(BoardSlot s) => '${s.startLocal}–${s.endLocal}';

/// A person as a small chip; mine is highlighted.
Widget _person(
  BuildContext context,
  BoardSlot s,
  String? myId, {
  bool showGroup = false,
  int publishedRevision = 0,
}) {
  final mine = s.userId != null && s.userId == myId;
  final l10n = AppLocalizations.of(context);
  if (!s.filled) {
    return Chip(
      label: Text(l10n.boardOpenSlot),
      visualDensity: VisualDensity.compact,
    );
  }
  final changed = publishedRevision > 1 && s.changedRev == publishedRevision;
  return Chip(
    key: mine ? const Key('my-duty-chip') : null,
    avatar: AvatarView(
      name: s.userName ?? '?',
      photoPath: s.userPhoto,
      radius: 12,
    ),
    label: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            [
              s.userName ?? '',
              if (s.rankTitle != null) s.rankTitle!,
              if (showGroup && s.memberGroupName != null) s.memberGroupName!,
            ].join(' · '),
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: mine ? onBrand : textDark,
              fontWeight: mine ? FontWeight.w800 : FontWeight.w400,
            ),
          ),
        ),
        if (changed) ...[
          const SizedBox(width: 4),
          Icon(
            Icons.update,
            size: 14,
            color: mine ? onBrand : navy,
            key: const Key('changed-chip'),
          ),
        ],
      ],
    ),
    backgroundColor: mine ? navy : surfaceSoft,
    visualDensity: VisualDensity.compact,
  );
}

class _ByDay extends StatelessWidget {
  const _ByDay({required this.board, required this.myId});

  final ScheduleBoard board;
  final String? myId;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final days = <DateTime, Map<String, List<BoardSlot>>>{};
    for (final s in board.slots) {
      days.putIfAbsent(s.date, () => {}).putIfAbsent(s.rowKey, () => []).add(s);
    }
    return ListView(
      children: [
        for (final day in days.entries) ...[
          _Heading(DateFormat.MMMEd(locale).format(day.key)),
          for (final row in day.value.values)
            ListTile(
              title: Text('${row.first.postName} · ${row.first.shiftName}'),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 0,
                  children: [
                    for (final s in row)
                      _person(
                        context,
                        s,
                        myId,
                        showGroup: board.isJoint,
                        publishedRevision: board.publishedRevision,
                      ),
                  ],
                ),
              ),
              trailing: Text(_time(row.first)),
            ),
        ],
      ],
    );
  }
}

class _ByPost extends StatelessWidget {
  const _ByPost({required this.board, required this.myId});

  final ScheduleBoard board;
  final String? myId;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final posts = <String, Map<DateTime, List<BoardSlot>>>{};
    for (final s in board.slots) {
      posts
          .putIfAbsent('${s.dutyName} · ${s.postName}', () => {})
          .putIfAbsent(s.date, () => [])
          .add(s);
    }
    return ListView(
      children: [
        for (final post in posts.entries) ...[
          _Heading(post.key),
          for (final day in post.value.entries)
            ListTile(
              title: Text(DateFormat.MMMEd(locale).format(day.key)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 6,
                  children: [
                    for (final s in day.value)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${s.shiftName} ${_time(s)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          _person(
                            context,
                            s,
                            myId,
                            showGroup: board.isJoint,
                            publishedRevision: board.publishedRevision,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _ByMember extends StatelessWidget {
  const _ByMember({required this.board, required this.myId});

  final ScheduleBoard board;
  final String? myId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final people = <String, List<BoardSlot>>{};
    for (final s in board.slots.where((s) => s.filled)) {
      people.putIfAbsent(s.userId!, () => []).add(s);
    }
    final ids = people.keys.toList()
      ..sort((a, b) {
        if (a == myId) return -1;
        if (b == myId) return 1;
        return (people[a]!.first.userName ?? '').compareTo(
          people[b]!.first.userName ?? '',
        );
      });
    if (ids.isEmpty) return Center(child: Text(l10n.viewNobody));
    return ListView(
      children: [
        for (final id in ids) ...[
          _Heading(
            '${people[id]!.first.userName}'
            '${people[id]!.first.rankTitle == null ? '' : ' · ${people[id]!.first.rankTitle}'}'
            ' (${people[id]!.length})',
            highlight: id == myId,
          ),
          for (final s in people[id]!)
            ListTile(
              dense: true,
              title: Text(
                '${DateFormat.MMMEd(locale).format(s.date)} · ${s.postName} · ${s.shiftName}',
              ),
              trailing: Text(_time(s)),
            ),
        ],
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.highlight = false});

  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: highlight ? navy : surfaceSoft,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: highlight ? onBrand : textDark,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
