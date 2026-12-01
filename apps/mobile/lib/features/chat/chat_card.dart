import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../rosters/table_grid.dart';
import '../rosters/table_layout.dart';
import 'chat_models.dart';

/// A table the server posted in a group chat: a schedule or the days of a task that was shared.
class ChatTable {
  const ChatTable({
    required this.title,
    required this.subtitle,
    required this.columns,
    required this.rows,
    required this.footer,
  });

  final String title;
  final String subtitle;
  final List<String> columns;
  final List<List<String>> rows;
  final String footer;

  /// Reads the body of a CARD message, or null when it is not a table.
  static ChatTable? tryParse(String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      return ChatTable(
        title: (j['title'] as String?) ?? '',
        subtitle: (j['subtitle'] as String?) ?? '',
        columns: ((j['columns'] as List?) ?? const []).cast<String>(),
        rows: ((j['rows'] as List?) ?? const [])
            .map((r) => (r as List).map((c) => '$c').toList())
            .toList(),
        footer: (j['footer'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }
}

/// A table shared from Tables, as it looks: merged cells, header rows and columns, styles.
class ChatGrid {
  const ChatGrid({
    required this.title,
    required this.subtitle,
    required this.footer,
    required this.layout,
    required this.texts,
  });

  final String title;
  final String subtitle;
  final String footer;

  /// Its rows, columns, merges and styles.
  final TableLayout layout;

  /// What each shown cell says, by its top-left cell.
  final Map<String, String> texts;

  /// Reads the body of a CARD message, or null when it is not a shared grid.
  static ChatGrid? tryParse(String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      if (j['v'] != 2 || j['grid'] is! Map) return null;
      final g = (j['grid'] as Map).cast<String, dynamic>();
      return ChatGrid(
        title: (j['title'] as String?) ?? '',
        subtitle: (j['subtitle'] as String?) ?? '',
        footer: (j['footer'] as String?) ?? '',
        layout: TableLayout.fromJson({
          ...g,
          'cells': {
            for (final e in ((g['s'] as Map?) ?? const {}).entries)
              e.key: {'t': CellType.text, ...(e.value as Map)},
          },
        }),
        texts: ((g['t'] as Map?) ?? const {}).map(
          (k, v) => MapEntry(k as String, '$v'),
        ),
      );
    } catch (_) {
      return null;
    }
  }
}

/// What the chats list shows for a table: "📋 Title".
String cardPreview(String? body) {
  final t = body == null ? null : ChatTable.tryParse(body);
  return t == null ? '' : '\u{1F4CB} ${t.title}';
}

/// The table of a shared schedule or task, drawn as a card: a navy title bar with the period, a
/// header row, striped rows (the first column in bold) and who shared it. Wide tables scroll
/// sideways.
class ChatCard extends StatelessWidget {
  const ChatCard({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final grid = ChatGrid.tryParse(message.body);
    final table = grid == null ? ChatTable.tryParse(message.body) : null;
    if (grid == null && table == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 32),
        child: Center(child: Text(message.body)),
      );
    }
    final text = Theme.of(context).textTheme;
    final time = DateFormat.Hm(
      Localizations.localeOf(context).toString(),
    ).format(message.createdAt.toLocal());
    return Padding(
      key: Key('card-${message.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderSoft),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: navy,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.event_note_outlined,
                      color: white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          grid?.title ?? table!.title,
                          key: const Key('card-title'),
                          style: text.titleMedium?.copyWith(
                            color: white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if ((grid?.subtitle ?? table!.subtitle).isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              grid?.subtitle ?? table!.subtitle,
                              key: const Key('card-subtitle'),
                              style: text.bodySmall?.copyWith(
                                color: const Color(0xCCFFFFFF),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (grid != null)
              SizedBox(
                key: const Key('card-grid'),
                height: (grid.layout.rows * 38.0 + 2).clamp(40.0, 380.0),
                child: TableGrid(
                  layout: grid.layout,
                  rowHeight: 38,
                  widthScale: 0.85,
                  content: (context, r, c, cell) =>
                      Text(grid.texts[TableLayout.key(r, c)] ?? ''),
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: MediaQuery.sizeOf(context).width - 26,
                  ),
                  child: Table(
                    key: const Key('card-table'),
                    defaultColumnWidth: const IntrinsicColumnWidth(),
                    border: const TableBorder(
                      horizontalInside: BorderSide(color: borderSoft),
                    ),
                    children: [
                      if (table!.columns.isNotEmpty)
                        TableRow(
                          decoration: const BoxDecoration(
                            color: Color(0xFFE8ECF4),
                          ),
                          children: [
                            for (final c in table.columns)
                              _Cell(c, header: true),
                          ],
                        ),
                      for (var i = 0; i < table.rows.length; i++)
                        TableRow(
                          decoration: BoxDecoration(
                            color: i.isOdd ? surfaceSoft : white,
                          ),
                          children: [
                            for (var c = 0; c < table.columns.length; c++)
                              _Cell(
                                c < table.rows[i].length
                                    ? table.rows[i][c]
                                    : '',
                                strong: c == 0,
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      grid?.footer ?? table!.footer,
                      key: const Key('card-footer'),
                      style: text.bodySmall?.copyWith(color: textDark),
                    ),
                  ),
                  Text(time, style: text.labelSmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.text, {this.header = false, this.strong = false});

  final String text;
  final bool header;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 190),
      child: Text(
        text,
        style: TextStyle(
          fontSize: header ? 12 : 13,
          fontWeight: header || strong ? FontWeight.w700 : FontWeight.w400,
          color: header ? navy : textDark,
        ),
      ),
    ),
  );
}
