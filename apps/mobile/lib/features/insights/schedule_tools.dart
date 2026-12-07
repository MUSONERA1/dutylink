import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../schedules/board_controller.dart';
import '../schedules/schedule_actions.dart';
import '../schedules/schedules_models.dart';
import 'insights_api.dart';

/// "Not scheduled": members with no duty in this schedule, and a way to put them on an open slot.
Future<void> showUnscheduled(
  BuildContext context,
  WidgetRef ref, {
  required ScheduleBoard board,
  required BoardController controller,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.7,
    maxChildSize: 0.95,
    builder: (ctx, scroll) =>
        _UnscheduledSheet(board: board, controller: controller, scroll: scroll),
  ),
);

class _UnscheduledSheet extends ConsumerWidget {
  const _UnscheduledSheet({
    required this.board,
    required this.controller,
    required this.scroll,
  });

  final ScheduleBoard board;
  final BoardController controller;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(unscheduledProvider(board.id));
    return list.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
      data: (members) => ListView(
        controller: scroll,
        children: [
          ListTile(
            title: Text(
              l10n.notScheduledTitle(members.length),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Text(l10n.notScheduledHelp),
          ),
          if (members.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.notScheduledNobody),
            ),
          for (final m in members)
            ListTile(
              key: Key('unscheduled-${m.displayName}'),
              leading: Icon(
                m.available ? Icons.check_circle_outline : Icons.block,
              ),
              title: Text(m.displayName),
              subtitle: Text(
                [
                  if (m.rankTitle != null) m.rankTitle!,
                  m.available
                      ? l10n.pickerAvailable
                      : (m.availability == 'SICK'
                            ? l10n.statusSick
                            : m.availability == 'BREAK'
                            ? l10n.statusBreak
                            : l10n.problemLeave('').trim()),
                ].join(' · '),
              ),
              trailing: TextButton(
                key: Key('assign-${m.displayName}'),
                onPressed: () async {
                  final slot = await _pickOpenSlot(context, board);
                  if (slot == null || !context.mounted) return;
                  Navigator.pop(context);
                  try {
                    await runWithConfirmation(context, controller, [
                      {'op': 'assign', 'slot': slot.id, 'user': m.userId},
                    ]);
                    ref.invalidate(unscheduledProvider(board.id));
                  } catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                },
                child: Text(l10n.notScheduledAssign),
              ),
            ),
        ],
      ),
    );
  }

  Future<BoardSlot?> _pickOpenSlot(BuildContext context, ScheduleBoard board) {
    final l10n = AppLocalizations.of(context);
    final fmt = DateFormat.MMMEd(Localizations.localeOf(context).toString());
    final open = board.slots.where((s) => !s.filled).toList();
    return showDialog<BoardSlot>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.notScheduledPickSlot),
        children: [
          if (open.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.notScheduledNoOpen),
            ),
          SizedBox(
            width: double.maxFinite,
            height: 320,
            child: ListView(
              children: [
                for (final s in open.take(60))
                  SimpleDialogOption(
                    key: Key('open-${s.id}'),
                    onPressed: () => Navigator.pop(ctx, s),
                    child: Text(
                      '${fmt.format(s.date)} · ${s.postName} · ${s.shiftName} ${s.startLocal}–${s.endLocal}',
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The revisions of a shared schedule, newest first, with what changed.
class RevisionsScreen extends ConsumerWidget {
  const RevisionsScreen({super.key, required this.scheduleId});

  final String scheduleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(revisionsProvider(scheduleId));
    final locale = Localizations.localeOf(context).toString();
    final fmt = DateFormat.MMMEd(locale);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.revisionsTitle)),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (all) => all.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l10n.revisionsNone, textAlign: TextAlign.center),
                ),
              )
            : ListView(
                children: [
                  for (final r in all)
                    ExpansionTile(
                      key: Key('revision-${r.number}'),
                      initiallyExpanded: r == all.first,
                      title: Text(l10n.revisionNumber(r.number)),
                      subtitle: Text(
                        '${DateFormat.MMMd(locale).add_Hm().format(r.createdAt.toLocal())} · ${r.byName ?? ''} · '
                        '${l10n.revisionCounts(r.added, r.removed)}',
                      ),
                      children: [
                        for (final c in r.changes)
                          ListTile(
                            dense: true,
                            title: Text(
                              '${c.post} · ${c.shift} · ${fmt.format(c.date)}',
                            ),
                            subtitle: Text(
                              '${c.from ?? l10n.boardOpenSlot} → ${c.to ?? l10n.boardOpenSlot}',
                            ),
                          ),
                      ],
                    ),
                ],
              ),
      ),
    );
  }
}

/// An A4 landscape PDF of the schedule for the notice board: posts and shifts down the side, days
/// across the top, names in the cells. A roster longer than a week prints as one table per week, so
/// a month stays readable.
Future<Uint8List> buildSchedulePdf(
  ScheduleBoard board, {
  String locale = 'en',
  ByteData? regular,
  ByteData? bold,
}) async {
  // Dates are formatted outside any widget here, so the locale data must be loaded first.
  await initializeDateFormatting(locale);
  final doc = pw.Document(
    title: board.name,
    author: 'DutyLink',
    theme: regular == null
        ? null
        : pw.ThemeData.withFont(
            base: pw.Font.ttf(regular),
            bold: pw.Font.ttf(bold ?? regular),
          ),
  );
  final dayFmt = DateFormat('EEE d MMM', locale);
  final days = <DateTime>[];
  for (
    var d = board.startDate;
    !d.isAfter(board.endDate);
    d = d.add(const Duration(days: 1))
  ) {
    days.add(d);
  }
  final rows = <String, List<BoardSlot>>{};
  for (final s in board.slots) {
    rows.putIfAbsent(s.rowKey, () => []).add(s);
  }
  final keys = rows.keys.toList()
    ..sort((a, b) {
      final x = rows[a]!.first;
      final y = rows[b]!.first;
      final c = x.dutyName.compareTo(y.dutyName);
      if (c != 0) return c;
      final p = x.postName.compareTo(y.postName);
      return p != 0 ? p : x.startOrder.compareTo(y.startOrder);
    });

  const navy = PdfColor.fromInt(0xFF1B3168);
  pw.Widget weekTable(List<DateTime> days) => pw.TableHelper.fromTextArray(
    headerCount: 1,
    cellAlignment: pw.Alignment.topLeft,
    headerStyle: pw.TextStyle(
      fontSize: 8,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.white,
    ),
    headerDecoration: const pw.BoxDecoration(color: navy),
    cellStyle: const pw.TextStyle(fontSize: 7.5),
    cellPadding: const pw.EdgeInsets.all(3),
    columnWidths: {0: const pw.FixedColumnWidth(90)},
    headers: ['', for (final d in days) dayFmt.format(d)],
    data: [
      for (final k in keys)
        [
          '${rows[k]!.first.postName}\n${rows[k]!.first.shiftName}\n${rows[k]!.first.startLocal}-${rows[k]!.first.endLocal}',
          for (final d in days)
            rows[k]!
                .where((s) => s.date == d)
                .map((s) => s.filled ? (s.userName ?? '') : '-')
                .join('\n'),
        ],
    ],
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
      header: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            board.name,
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: navy,
            ),
          ),
          pw.Text(
            '${DateFormat.yMMMd(locale).format(board.startDate)} - ${DateFormat.yMMMd(locale).format(board.endDate)}',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 8),
        ],
      ),
      build: (_) => [
        for (final (i, week) in weeksOf(days).indexed) ...[
          if (i > 0) pw.SizedBox(height: 14),
          weekTable(week),
        ],
      ],
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'DutyLink · ${ctx.pageNumber}/${ctx.pagesCount}',
          style: const pw.TextStyle(fontSize: 8),
        ),
      ),
    ),
  );
  return doc.save();
}

/// The days of a roster in blocks of seven (the last block may be shorter), one table each.
List<List<DateTime>> weeksOf(List<DateTime> days) => [
  for (var w = 0; w < days.length; w += 7)
    days.sublist(w, w + 7 > days.length ? days.length : w + 7),
];

/// Builds the PDF and offers it to the share sheet (print, messages, files...).
Future<void> exportSchedulePdf(
  BuildContext context,
  ScheduleBoard board,
) async {
  final locale = Localizations.localeOf(context).toString();
  try {
    final bytes = await buildSchedulePdf(
      board,
      locale: locale,
      regular: await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
      bold: await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${board.name.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')}.pdf',
    );
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
