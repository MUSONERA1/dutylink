import 'package:dutylink/features/rosters/table_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const text = LayoutCell(text: 'x');

  TableLayout grid({
    int rows = 4,
    int cols = 3,
    List<CellMerge> merges = const [],
    Map<String, LayoutCell> cells = const {},
    int hr = 0,
    int hc = 0,
  }) => TableLayout(
    rows: rows,
    cols: cols,
    headerRows: hr,
    headerCols: hc,
    merges: merges,
    cells: cells,
  );

  group('reading a table', () {
    test('merged cells show once, through their top-left cell', () {
      final t = grid(
        merges: const [CellMerge(1, 0, 2, 2)],
        cells: const {'1:0': LayoutCell(text: 'Monday')},
      );
      expect(t.anchorOf(2, 1), (1, 0));
      expect(t.cellAt(2, 1).text, 'Monday');
      expect(t.anchors, isNot(contains((2, 1))));
      expect(t.anchors.length, 4 * 3 - 3);
    });

    test('a selection grows to hold every merge it touches', () {
      final t = grid(merges: const [CellMerge(1, 1, 2, 2)]);
      expect(t.expand(const GridRect(0, 0, 1, 1)), const GridRect(0, 0, 2, 2));
    });

    test('the day of a row comes from a date cell on it or merged over it', () {
      final t = grid(
        merges: const [CellMerge(1, 0, 2, 1)],
        cells: const {'1:0': LayoutCell(type: CellType.date, day: 3)},
      );
      expect(t.dayOfRow(2), 3);
      expect(t.dayOfRow(0), isNull);
    });

    test('the json the server keeps comes back the same', () {
      final t = TableStarters.week(
        days: const [1, 3],
        lines: 2,
        lineNames: const ['AM', 'PM'],
        columns: const ['Gate'],
      ).withHeaders(1, 2);
      final again = TableLayout.fromJson(t.toJson());
      expect(again.toJson(), t.toJson());
      expect(again.merges, t.merges);
      expect(again.cells, t.cells..removeWhere((_, c) => c.isBlank));
    });
  });

  group('rows and columns', () {
    test(
      'a row inserted inside a merge makes it taller; content moves down',
      () {
        final t = grid(
          merges: const [CellMerge(1, 0, 2, 1)],
          cells: const {'1:0': text, '3:2': text},
        ).insertRow(2);
        expect(t.rows, 5);
        expect(t.merges, const [CellMerge(1, 0, 3, 1)]);
        expect(t.cells.keys, containsAll(['1:0', '4:2']));
      },
    );

    test('a row inserted above a merge moves it', () {
      final t = grid(merges: const [CellMerge(1, 0, 2, 1)]).insertRow(1);
      expect(t.merges, const [CellMerge(2, 0, 2, 1)]);
    });

    test('deleting the first row of a merge keeps its content', () {
      final t = grid(
        merges: const [CellMerge(1, 0, 3, 1)],
        cells: const {
          '1:0': LayoutCell(text: 'Monday'),
          '3:1': text,
        },
      ).deleteRow(1);
      expect(t.merges, const [CellMerge(1, 0, 2, 1)]);
      expect(t.cellAt(1, 0).text, 'Monday');
      expect(t.cells.keys, contains('2:1'));
    });

    test('a merge reduced to one cell is no merge any more', () {
      final t = grid(merges: const [CellMerge(1, 0, 2, 1)]).deleteRow(2);
      expect(t.merges, isEmpty);
    });

    test('columns behave the same, with their widths', () {
      final t = grid(
        merges: const [CellMerge(0, 0, 1, 2)],
      ).setWidth(2, 200).insertCol(1);
      expect(t.cols, 4);
      expect(t.merges, const [CellMerge(0, 0, 1, 3)]);
      expect(t.widths, [120, 120, 120, 200]);
      final back = t.deleteCol(1);
      expect(back.widths, [120, 120, 200]);
      expect(back.merges, const [CellMerge(0, 0, 1, 2)]);
    });

    test('titles grow when a row is added inside them', () {
      expect(grid(hr: 1).insertRow(0).headerRows, 2);
      expect(grid(hr: 1).insertRow(1).headerRows, 1);
      expect(grid(hr: 2).deleteRow(0).headerRows, 1);
    });

    test(
      'limits: a table keeps one row and one column, and has at most 80 by 16',
      () {
        expect(
          () => grid(rows: 1).deleteRow(0),
          throwsA(
            isA<LayoutError>().having((e) => e.reason, 'reason', 'last-row'),
          ),
        );
        expect(
          () => grid(cols: TableLayout.maxCols).insertCol(0),
          throwsA(
            isA<LayoutError>().having((e) => e.reason, 'reason', 'max-cols'),
          ),
        );
      },
    );
  });

  group('merging and splitting', () {
    test('merging keeps the first content and drops what was under it', () {
      final t = grid(
        cells: const {
          '1:1': LayoutCell(text: 'A'),
          '2:2': LayoutCell(text: 'B'),
        },
      ).merge(const GridRect(1, 1, 2, 2));
      expect(t.merges, const [CellMerge(1, 1, 2, 2)]);
      expect(t.cellAt(2, 2).text, 'A');
      expect(t.cells.containsKey('2:2'), isFalse);
    });

    test('merging over merges takes them in', () {
      final t = grid(
        merges: const [CellMerge(1, 1, 2, 1)],
      ).merge(const GridRect(1, 1, 1, 2));
      expect(t.merges, const [CellMerge(1, 1, 2, 2)]);
    });

    test('a merge cannot cross the titles', () {
      expect(
        () => grid(hr: 1).merge(const GridRect(0, 0, 1, 0)),
        throwsA(isA<LayoutError>()),
      );
      expect(
        () => grid(merges: const [CellMerge(0, 0, 2, 1)]).withHeaders(1, 0),
        throwsA(isA<LayoutError>()),
      );
    });

    test('splitting gives separate cells; the content stays top-left', () {
      final t = grid(
        merges: const [CellMerge(1, 1, 2, 2)],
        cells: const {'1:1': LayoutCell(text: 'A')},
      ).split(2, 2);
      expect(t.merges, isEmpty);
      expect(t.cellAt(1, 1).text, 'A');
    });
  });

  group('cells and sheets', () {
    test('cells change together; their style stays', () {
      final t = grid(cells: const {'1:0': LayoutCell(text: 'old', bold: true)})
          .setCells(const [
            (1, 0),
            (2, 0),
            (3, 0),
          ], (c, i) => c.copyWith(type: CellType.date, day: i));
      expect(t.cellAt(1, 0).bold, isTrue);
      expect([for (var r = 1; r <= 3; r++) t.cellAt(r, 0).day], [0, 1, 2]);
    });

    test('shorter sheets bring dates past their last day back onto it', () {
      final t = grid(
        cells: const {'1:0': LayoutCell(type: CellType.date, day: 6)},
      ).withPeriod(3, false);
      expect(t.periodDays, 3);
      expect(t.cellAt(1, 0).day, 2);
    });

    test('a place of data needs its list before saving', () {
      final t = grid(
        cells: const {
          '1:1': LayoutCell(type: CellType.fill, source: FillSource.list),
        },
      );
      expect(t.problem, 'fill-data');
      expect(
        t.setCells(const [(1, 1)], (c, _) => c.copyWith(listId: 'l1')).problem,
        isNull,
      );
    });
  });

  group('filling', () {
    test(
      'choosing the data of a place gives it to the empty places of its column',
      () {
        final t = TableStarters.blank(rows: 4, cols: 2)
            .setCells(
              const [(2, 0)],
              (c, _) =>
                  const LayoutCell(text: 'Note'), // a title written in the body
            )
            .fillColumn(0, FillSource.list, 'l1')
            .fillColumn(1, FillSource.people, null);
        expect(t.cellAt(1, 0).listId, 'l1');
        expect(t.cellAt(2, 0).text, 'Note'); // titles stay
        expect(t.cellAt(3, 0).max, 20);
        expect(t.columnPlace(1)?.source, FillSource.people);
        expect(t.isTitle(0, 0), isTrue); // the title row
        // A column already holding something keeps it unless all are changed.
        expect(
          t.fillColumn(0, FillSource.text, null).cellAt(1, 0).listId,
          'l1',
        );
        expect(
          t.fillColumn(0, FillSource.text, null, all: true).cellAt(1, 0).source,
          FillSource.text,
        );
      },
    );

    test('how many are picked automatically travels with the place', () {
      const place = LayoutCell(
        type: CellType.fill,
        source: FillSource.people,
        max: 20,
        pick: 2,
      );
      expect(LayoutCell.fromJson(place.toJson()), place);
      expect(place.toJson()['pick'], 2);
      expect(
        const LayoutCell(type: CellType.fill).toJson().containsKey('pick'),
        isFalse,
      );
    });
  });

  group('starters', () {
    test(
      'a week of days split into named lines, a place under each column',
      () {
        final t = TableStarters.week(
          days: const [1, 2],
          lines: 2,
          lineNames: const ['Lunch', 'Dinner'],
          columns: const ['Meal', 'Cook'],
          dayTitle: 'Day',
        );
        expect((t.rows, t.cols, t.headerRows, t.headerCols), (5, 4, 1, 2));
        expect(t.merges, const [CellMerge(1, 0, 2, 1), CellMerge(3, 0, 2, 1)]);
        expect(
          t.cellAt(3, 0),
          const LayoutCell(type: CellType.date, day: 1, bold: true),
        );
        expect(t.cellAt(2, 1).text, 'Dinner');
        // The cells under the titles are to fill: nothing chosen yet.
        expect(t.fills, isEmpty);
        expect(t.isTitle(1, 0), isTrue);
        expect(t.isTitle(1, 2), isFalse);
        expect(t.startMonday, isTrue);
      },
    );

    test('calendar days: one dated row per day of the sheet', () {
      final t = TableStarters.calendar(days: 10);
      expect(t.rows, 11);
      expect(t.periodDays, 10);
      expect(t.dayOfRow(10), 9);
    });

    test('a blank table has a first row for titles', () {
      final t = TableStarters.blank(rows: 3, cols: 2);
      expect(t.headerRows, 1);
      expect(t.cellAt(0, 1).bold, isTrue);
      expect(t.fills, isEmpty);
    });
  });
}
