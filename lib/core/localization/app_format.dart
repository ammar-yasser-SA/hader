import 'app_language_controller.dart';

/// Dates, times and numbers in English or Arabic (Eastern digits).
class AppFormat {
  AppFormat._();

  static bool get _ar => AppLanguageController.instance.isArabic;

  static const List<String> _weekEn = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const List<String> _weekAr = <String>[
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  static const List<String> _monthEn = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const List<String> _monthAr = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  /// Latin digits to Eastern Arabic digits when the app is in Arabic.
  static String n(Object value) {
    final String s = value.toString();
    if (!_ar) return s;
    const String east = '٠١٢٣٤٥٦٧٨٩';
    return s.replaceAllMapped(
      RegExp('[0-9]'),
      (Match m) => east[int.parse(m[0]!)],
    );
  }

  static String monthName(int month) => (_ar ? _monthAr : _monthEn)[month - 1];

  static String weekday(DateTime d) => (_ar ? _weekAr : _weekEn)[d.weekday - 1];

  /// "Wed" / "الأربعاء".
  static String weekdayShort(DateTime d) =>
      _ar ? _weekAr[d.weekday - 1] : _weekEn[d.weekday - 1].substring(0, 3);

  /// "Wednesday, 9 December 2026".
  static String longDate(DateTime d) => _ar
      ? '${weekday(d)}، ${n(d.day)} ${monthName(d.month)} ${n(d.year)}'
      : '${weekday(d)}, ${d.day} ${monthName(d.month)} ${d.year}';

  /// "9 Dec 2026".
  static String shortDate(DateTime d) => _ar
      ? '${n(d.day)} ${monthName(d.month)} ${n(d.year)}'
      : '${d.day} ${monthName(d.month).substring(0, 3)} ${d.year}';

  /// "9 Dec" / "٩ ديسمبر".
  static String dayMonth(DateTime d) => _ar
      ? '${n(d.day)} ${monthName(d.month)}'
      : '${d.day} ${monthName(d.month).substring(0, 3)}';

  /// "December 2026".
  static String monthYear(int month, int year) =>
      '${monthName(month)} ${n(year)}';

  /// "9:05 AM" / "٩:٠٥ ص".
  static String time(DateTime d) {
    final int h12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final String m = d.minute.toString().padLeft(2, '0');
    final String period = d.hour >= 12
        ? (_ar ? 'م' : 'PM')
        : (_ar ? 'ص' : 'AM');
    return n('$h12:$m $period');
  }

  /// "05:12:33" timer.
  static String clock(Duration d) {
    if (d.isNegative) d = Duration.zero;
    String two(int v) => v.toString().padLeft(2, '0');
    return n(
      '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}',
    );
  }

  /// "8h 08m" / "٨س ٠٨د".
  static String hoursMinutes(Duration d) {
    if (d.isNegative) d = Duration.zero;
    final String m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    return n(_ar ? '${d.inHours}س $mد' : '${d.inHours}h ${m}m');
  }

  /// "984 m" / "4.3 km".
  static String distance(double meters) => meters >= 1000
      ? n(
          _ar
              ? '${(meters / 1000).toStringAsFixed(1)} كم'
              : '${(meters / 1000).toStringAsFixed(1)} km',
        )
      : n(_ar ? '${meters.round()} م' : '${meters.round()} m');
}
