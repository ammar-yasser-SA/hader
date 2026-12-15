import 'package:hader/core/data/admin_store.dart';
import 'package:hader/features/attendance/controller/attendance_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // March 2026: the 1st is a Sunday. Fri/Sat are weekend.
  test('month stats count present, late and absent workdays', () {
    final MonthlyAttendanceStats stats = AttendanceController.computeMonthStats(
      checkIns: <DateTime>[
        DateTime(2026, 3, 1, 9, 0), // on time
        DateTime(2026, 3, 2, 9, 15), // on time (cutoff is inclusive)
        DateTime(2026, 3, 3, 9, 16), // late
      ],
      year: 2026,
      month: 3,
      now: DateTime(2026, 3, 5, 12),
    );
    // Workdays up to Mar 5 (Sun-Thu): 1,2,3,4,5 = 5.
    expect(stats.present, 3);
    expect(stats.late, 1);
    expect(stats.absent, 2);
  });

  test('future month has no absences', () {
    final MonthlyAttendanceStats stats = AttendanceController.computeMonthStats(
      checkIns: <DateTime>[],
      year: 2026,
      month: 12,
      now: DateTime(2026, 3, 5),
    );
    expect(stats.absent, 0);
    expect(stats.present, 0);
  });

  test('work rules: defaults, saved map and missing fields', () {
    const CompanySettings defaults = CompanySettings();
    expect(defaults.lateCutoffMinute, 9 * 60 + 15);
    expect(defaults.weekendDays, <int>[DateTime.friday, DateTime.saturday]);
    final CompanySettings custom = CompanySettings.fromMap(
      const CompanySettings(
        lateCutoffMinute: 8 * 60 + 30,
        weekendDays: <int>[DateTime.saturday, DateTime.sunday],
        breakMinute: 13 * 60,
        shiftHours: 9,
      ).toMap(),
    );
    expect(custom.lateCutoffMinute, 510);
    expect(custom.weekendDays, <int>[6, 7]);
    expect(custom.breakMinute, 780);
    expect(custom.shiftHours, 9);
    // An old or partial document falls back to the defaults.
    final CompanySettings partial = CompanySettings.fromMap(<String, dynamic>{
      'shiftHours': 7,
    });
    expect(partial.lateCutoffMinute, 555);
    expect(partial.breakMinute, 900);
  });
}
