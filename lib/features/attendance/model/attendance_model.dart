import '../../../core/data/admin_store.dart';
import '../../../core/services/location_service.dart';

/// What the employee screens show; built by AttendanceController.
class AttendanceModel {
  const AttendanceModel({
    required this.userName,
    required this.userRole,
    required this.userEmail,
    required this.dateLabel,
    required this.month,
    this.present,
    this.absent,
    this.late,
    this.monthRecords = const <AttendanceRecord>[],
    this.location,
  });

  final String userName;
  final String userRole;
  final String userEmail;
  final String dateLabel;

  /// Selected month (1-12) of the current year.
  final int month;

  /// Null until the month has loaded.
  final int? present;
  final int? absent;
  final int? late;

  /// Real records of the selected month, for the daily list.
  final List<AttendanceRecord> monthRecords;

  /// Latest GPS check; null while the first one runs.
  final LocationCheck? location;

  AttendanceModel copyWith({
    String? dateLabel,
    int? month,
    int? present,
    int? absent,
    int? late,
    List<AttendanceRecord>? monthRecords,
    LocationCheck? location,
  }) {
    return AttendanceModel(
      userName: userName,
      userRole: userRole,
      userEmail: userEmail,
      dateLabel: dateLabel ?? this.dateLabel,
      month: month ?? this.month,
      present: present ?? this.present,
      absent: absent ?? this.absent,
      late: late ?? this.late,
      monthRecords: monthRecords ?? this.monthRecords,
      location: location ?? this.location,
    );
  }
}
