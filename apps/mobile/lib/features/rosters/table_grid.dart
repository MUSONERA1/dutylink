import 'package:flutter/material.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';

import '../../app/theme.dart';
import 'table_layout.dart';

/// A table on screen, built on TableView: merged cells, header rows and columns that stay in place
/// while the rest scrolls both ways, and a selection. Used to make a table, to fill a sheet, and in the
/// chat.
class TableGrid extends StatelessWidget {
  const TableGrid({
    super.key,
    required this.layout,
    required this.content,
    this.selection,
    this.highlight,
    this.onTap,
    this.rowHeight = 44,
    this.widthScale = 1,
  });

  final TableLayout layout;

  /// What the top-left cell of each cell or merge shows.
  final Widget Function(BuildContext context, int row, int col, LayoutCell cell)
  content;

  /// Cells drawn as selected.
  final GridRect? selection;

  /// Cells drawn as picked (for moving or swapping).
  final bool Function(int row, int col)? highlight;
  final void Function(int row, int col)? onTap;
  final double rowHeight;

  /// Narrower columns in small places (the chat).
  final double widthScale;

  Color _background(int r, int c, LayoutCell cell) {
    if (cell.shade == CellShade.navy) return navy;
    if (cell.shade == CellShade.soft) return surfaceSoft;
    if (r < layout.headerRows || c < layout.headerCols) {
      return const Color(0xFFE8ECF4);
    }
    return white;
  }

  @override
  Widget build(BuildContext context) {
    return TableView.builder(
      key: const Key('table-grid'),
      rowCount: layout.rows,
      columnCount: layout.cols,
      pinnedRowCount: layout.headerRows < layout.rows ? layout.headerRows : 0,
      pinnedColumnCount: layout.headerCols < layout.cols
          ? layout.headerCols
          : 0,
      diagonalDragBehavior: DiagonalDragBehavior.free,
      columnBuilder: (c) =>
          TableSpan(extent: FixedTableSpanExtent(layout.width(c) * widthScale)),
      rowBuilder: (r) => TableSpan(extent: FixedTableSpanExtent(rowHeight)),
      cellBuilder: (context, v) {
        final m = layout.mergeAt(v.row, v.column);
        final (ar, ac) = m == null ? (v.row, v.column) : (m.row, m.col);
        final cell = layout.cellAt(ar, ac);
        final selected = selection?.contains(ar, ac) ?? false;
        final picked = highlight?.call(ar, ac) ?? false;
        final bg = _background(ar, ac, cell);
        return TableViewCell(
          rowMergeStart: m != null && m.rows > 1 ? m.row : null,
          rowMergeSpan: m != null && m.rows > 1 ? m.rows : null,
          columnMergeStart: m != null && m.cols > 1 ? m.col : null,
          columnMergeSpan: m != null && m.cols > 1 ? m.cols : null,
          child: GestureDetector(
            key: Key('cell-$ar-$ac'),
            behavior: HitTestBehavior.opaque,
            onTap: onTap == null ? null : () => onTap!(ar, ac),
            child: Container(
              decoration: BoxDecoration(
                color: picked ? const Color(0xFFFFF4D6) : bg,
                border: const Border(
                  right: BorderSide(color: borderSoft),
                  bottom: BorderSide(color: borderSoft),
                ),
              ),
              foregroundDecoration: selected
                  ? BoxDecoration(
                      border: Border.all(color: navy, width: 2),
                      color: navy.withValues(alpha: 0.06),
                    )
                  : null,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              alignment: switch (cell.align) {
                'c' => Alignment.center,
                'r' => Alignment.centerRight,
                _ => Alignment.centerLeft,
              },
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  color: cell.shade == CellShade.navy ? white : textDark,
                  fontWeight:
                      cell.bold ||
                          ar < layout.headerRows ||
                          ac < layout.headerCols
                      ? FontWeight.w700
                      : FontWeight.w400,
                  fontSize: 13,
                ),
                textAlign: switch (cell.align) {
                  'c' => TextAlign.center,
                  'r' => TextAlign.right,
                  _ => TextAlign.left,
                },
                maxLines: m != null && m.rows > 1 ? 2 * m.rows : 2,
                overflow: TextOverflow.ellipsis,
                child: content(context, ar, ac, cell),
              ),
            ),
          ),
        );
      },
    );
  }
}
