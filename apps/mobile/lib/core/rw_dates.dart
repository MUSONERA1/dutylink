import 'package:intl/date_symbol_data_custom.dart';
import 'package:intl/date_symbols.dart';

/// The intl package has no Kinyarwanda dates, so every DateFormat(…, 'rw') threw.
/// These are the Kinyarwanda names of the months and days (as in CLDR) with the
/// formats of British English: 24-hour clock, the day before the month.
void addKinyarwandaDates() {
  if (_added) return;
  _added = true;
  initializeDateFormattingCustom(
    locale: 'rw',
    symbols: DateSymbols(
      NAME: 'rw',
      ERAS: const ['BCE', 'CE'],
      ERANAMES: const ['Mbere ya Yezu', 'Nyuma ya Yezu'],
      NARROWMONTHS: _narrowMonths,
      STANDALONENARROWMONTHS: _narrowMonths,
      MONTHS: _months,
      STANDALONEMONTHS: _months,
      SHORTMONTHS: _shortMonths,
      STANDALONESHORTMONTHS: _shortMonths,
      WEEKDAYS: _weekdays,
      STANDALONEWEEKDAYS: _weekdays,
      SHORTWEEKDAYS: _shortWeekdays,
      STANDALONESHORTWEEKDAYS: _shortWeekdays,
      NARROWWEEKDAYS: _narrowWeekdays,
      STANDALONENARROWWEEKDAYS: _narrowWeekdays,
      SHORTQUARTERS: const ['I1', 'I2', 'I3', 'I4'],
      QUARTERS: const [
        'igihembwe cya mbere',
        'igihembwe cya kabiri',
        'igihembwe cya gatatu',
        'igihembwe cya kane',
      ],
      AMPMS: const ['AM', 'PM'],
      DATEFORMATS: const ['EEEE, d MMMM y', 'd MMMM y', 'd MMM y', 'dd/MM/y'],
      TIMEFORMATS: const ['HH:mm:ss zzzz', 'HH:mm:ss z', 'HH:mm:ss', 'HH:mm'],
      DATETIMEFORMATS: const ['{1}, {0}', '{1}, {0}', '{1}, {0}', '{1}, {0}'],
      FIRSTDAYOFWEEK: 0,
      WEEKENDRANGE: const [5, 6],
      FIRSTWEEKCUTOFFDAY: 3,
    ),
    patterns: _patterns,
  );
}

bool _added = false;

const _months = [
  'Mutarama',
  'Gashyantare',
  'Werurwe',
  'Mata',
  'Gicurasi',
  'Kamena',
  'Nyakanga',
  'Kanama',
  'Nzeri',
  'Ukwakira',
  'Ugushyingo',
  'Ukuboza',
];
const _shortMonths = [
  'Mut',
  'Gas',
  'Wer',
  'Mat',
  'Gic',
  'Kam',
  'Nya',
  'Kan',
  'Nze',
  'Ukw',
  'Ugu',
  'Uku',
];
const _narrowMonths = [
  'M',
  'G',
  'W',
  'M',
  'G',
  'K',
  'N',
  'K',
  'N',
  'U',
  'U',
  'U',
];
// From Sunday, as intl expects.
const _weekdays = [
  'Ku cyumweru',
  'Kuwa mbere',
  'Kuwa kabiri',
  'Kuwa gatatu',
  'Kuwa kane',
  'Kuwa gatanu',
  'Kuwa gatandatu',
];
const _shortWeekdays = ['Cyu', 'Mbe', 'Kab', 'Gtu', 'Kan', 'Gnu', 'Gnd'];
const _narrowWeekdays = ['C', 'M', 'K', 'G', 'K', 'G', 'G'];

const _patterns = {
  'd': 'd',
  'E': 'ccc',
  'EEEE': 'cccc',
  'LLL': 'LLL',
  'LLLL': 'LLLL',
  'M': 'L',
  'Md': 'dd/MM',
  'MEd': 'EEE dd/MM',
  'MMM': 'LLL',
  'MMMd': 'd MMM',
  'MMMEd': 'EEE d MMM',
  'MMMM': 'LLLL',
  'MMMMd': 'd MMMM',
  'MMMMEEEEd': 'EEEE d MMMM',
  'QQQ': 'QQQ',
  'QQQQ': 'QQQQ',
  'y': 'y',
  'yM': 'MM/y',
  'yMd': 'dd/MM/y',
  'yMEd': 'EEE, dd/MM/y',
  'yMMM': 'MMM y',
  'yMMMd': 'd MMM y',
  'yMMMEd': 'EEE, d MMM y',
  'yMMMM': 'MMMM y',
  'yMMMMd': 'd MMMM y',
  'yMMMMEEEEd': 'EEEE, d MMMM y',
  'yQQQ': 'QQQ y',
  'yQQQQ': 'QQQQ y',
  'H': 'HH',
  'Hm': 'HH:mm',
  'Hms': 'HH:mm:ss',
  'j': 'HH',
  'jm': 'HH:mm',
  'jms': 'HH:mm:ss',
  'jmv': 'HH:mm v',
  'jmz': 'HH:mm z',
  'jz': 'HH z',
  'm': 'm',
  'ms': 'mm:ss',
  's': 's',
  'v': 'v',
  'z': 'z',
  'zzzz': 'zzzz',
  'ZZZZ': 'ZZZZ',
};
