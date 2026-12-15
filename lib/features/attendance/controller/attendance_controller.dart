import 'dart:async';

import '../../../core/data/admin_store.dart';
import '../../../core/localization/app_language_controller.dart';
import '../../../core/localization/app_format.dart';
import '../../../core/services/location_service.dart';
import '../model/attendance_model.dart';

class MonthlyAttendanceStats {
  const MonthlyAttendanceStats({
    required this.present,
    required this.absent,
    required this.late,
  });

  final int present;
  final int absent;
  final int late;
}

class AttendanceController {
  AttendanceController() : _state = _buildBaseModel() {
    AppLanguageController.instance.modeListenable.addListener(_updateDateTime);
    _updateDateTime();
    // The date label only changes at midnight; a minute tick is enough.
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      _updateDateTime();
    });
    unawaited(selectMonth(_state.month));
  }

  static AttendanceModel _buildBaseModel() {
    final EmployeeRecord? me = AdminStore.instance.currentUser;
    return AttendanceModel(
      userName: me?.name ?? '',
      userRole: me?.role ?? '',
      userEmail: me?.email ?? '',
      dateLabel: '',
      month: DateTime.now().month,
    );
  }

  static CompanySettings get _rules => AdminStore.instance.company;

  /// A check-in after the company's cutoff (default 09:15) is late.
  static bool isLate(DateTime checkIn) => lateMinutes(checkIn) > 0;

  /// Minutes past the cutoff (0 when on time).
  static int lateMinutes(DateTime checkIn) {
    final int m = checkIn.hour * 60 + checkIn.minute - _rules.lateCutoffMinute;
    return m > 0 ? m : 0;
  }

  /// Company weekend (default Fri/Sat), same rule as the monthly stats.
  static bool isWeekend(DateTime day) =>
      _rules.weekendDays.contains(day.weekday);

  /// Present / absent / late for one month from real check-in times.
  static MonthlyAttendanceStats computeMonthStats({
    required List<DateTime> checkIns,
    required int year,
    required int month,
    required DateTime now,
  }) {
    final DateTime monthEnd = DateTime(year, month + 1, 0);
    final DateTime today = DateTime(now.year, now.month, now.day);
    int workDays = 0;
    for (int day = 1; day <= monthEnd.day; day++) {
      final DateTime date = DateTime(year, month, day);
      if (date.isAfter(today)) {
        break;
      }
      if (!isWeekend(date)) {
        workDays++;
      }
    }
    final int present = checkIns.length;
    final int late = checkIns.where(isLate).length;
    final int absent = workDays - present < 0 ? 0 : workDays - present;
    return MonthlyAttendanceStats(present: present, absent: absent, late: late);
  }

  final StreamController<AttendanceModel> _streamController =
      StreamController<AttendanceModel>.broadcast();
  late AttendanceModel _state;
  Timer? _ticker;

  Stream<AttendanceModel> get stream => _streamController.stream;
  AttendanceModel get state => _state;

  void refresh() {
    _updateDateTime();
    unawaited(selectMonth(_state.month));
  }

  Future<void> selectMonth(int month) async {
    if (month < 1 || month > 12) {
      return;
    }
    final DateTime now = DateTime.now();
    final List<AttendanceRecord> records;
    try {
      records = await AdminStore.instance.monthRecords(now.year, month);
    } catch (_) {
      return; // Offline or denied: keep the last shown numbers.
    }
    final MonthlyAttendanceStats stats = computeMonthStats(
      checkIns: records
          .map((AttendanceRecord r) => r.checkIn)
          .whereType<DateTime>()
          .toList(),
      year: now.year,
      month: month,
      now: now,
    );
    if (_streamController.isClosed) {
      return;
    }
    _state = _state.copyWith(
      month: month,
      present: stats.present,
      absent: stats.absent,
      late: stats.late,
      monthRecords: records,
    );
    _streamController.add(_state);
  }

  /// Shows the latest GPS result on the home screen.
  void setLocation(LocationCheck check) {
    if (_streamController.isClosed) {
      return;
    }
    _state = _state.copyWith(location: check);
    _streamController.add(_state);
  }

  void dispose() {
    AppLanguageController.instance.modeListenable.removeListener(
      _updateDateTime,
    );
    _ticker?.cancel();
    _streamController.close();
  }

  void _updateDateTime() {
    if (_streamController.isClosed) {
      return;
    }
    _state = _state.copyWith(dateLabel: AppFormat.longDate(DateTime.now()));
    _streamController.add(_state);
  }
}
