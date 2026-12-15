import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/notification_service.dart';

enum LeaveRequestStatus { pending, accepted, rejected }

class EmployeeRecord {
  EmployeeRecord({
    required this.id,
    required this.name,
    required this.role,
    this.email = '',
    this.isAdmin = false,
    this.deviceId,
    this.mustChangePassword = false,
  });

  factory EmployeeRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> d = doc.data() ?? <String, dynamic>{};
    return EmployeeRecord(
      id: doc.id,
      name: d['name'] as String? ?? '',
      role: d['role'] as String? ?? '',
      email: d['email'] as String? ?? '',
      isAdmin: d['isAdmin'] == true,
      deviceId: d['deviceId'] as String?,
      mustChangePassword: d['mustChangePassword'] == true,
    );
  }

  final String id;
  final String name;
  final String role;
  final String email;
  final bool isAdmin;

  /// SHA-256 of the linked phone's secret (null = not linked yet). The
  /// secret itself never leaves the phone except in write-only proofs.
  final String? deviceId;

  /// True after the admin creates the account with a temporary password.
  final bool mustChangePassword;
}

class SickLeaveRequestRecord {
  SickLeaveRequestRecord({
    required this.id,
    required this.employeeName,
    required this.days,
    required this.reason,
    required this.submittedAt,
    this.uid = '',
    this.status = LeaveRequestStatus.pending,
  });

  factory SickLeaveRequestRecord.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> d = doc.data();
    return SickLeaveRequestRecord(
      id: doc.id,
      uid: d['uid'] as String? ?? '',
      employeeName: d['employeeName'] as String? ?? '',
      days: (d['days'] as num?)?.toInt() ?? 0,
      reason: d['reason'] as String? ?? '',
      // Pending server timestamps read as null locally until the write lands.
      submittedAt: (d['submittedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: LeaveRequestStatus.values.firstWhere(
        (LeaveRequestStatus s) => s.name == d['status'],
        orElse: () => LeaveRequestStatus.pending,
      ),
    );
  }

  final String id;
  final String uid;
  final String employeeName;
  final int days;
  final String reason;
  final DateTime submittedAt;
  final LeaveRequestStatus status;
}

/// Today's attendance record for the signed-in employee.
class AttendanceDay {
  const AttendanceDay({this.checkIn, this.breakAt, this.checkOut});

  final DateTime? checkIn;
  final DateTime? breakAt;
  final DateTime? checkOut;
}

/// One employee's attendance doc, as the admin sees it.
class AttendanceRecord {
  const AttendanceRecord({
    required this.uid,
    this.checkIn,
    this.breakAt,
    this.checkOut,
    this.distance,
  });

  factory AttendanceRecord.fromMap(Map<String, dynamic> d) => AttendanceRecord(
    uid: d['uid'] as String? ?? '',
    checkIn: (d['checkIn'] as Timestamp?)?.toDate(),
    breakAt: (d['breakAt'] as Timestamp?)?.toDate(),
    checkOut: (d['checkOut'] as Timestamp?)?.toDate(),
    distance: (d['distance'] as num?)?.toInt(),
  );

  final String uid;
  final DateTime? checkIn;
  final DateTime? breakAt;
  final DateTime? checkOut;
  final int? distance;
}

/// Office spot and allowed check-in radius, set by an admin.
class OfficeLocation {
  const OfficeLocation({
    required this.lat,
    required this.lng,
    required this.radiusMeters,
  });

  final double lat;
  final double lng;
  final double radiusMeters;
}

/// Work rules set by the admin (settings/company). Defaults match the old
/// fixed values: late after 09:15, Fri/Sat weekend, break 15:00, 8 h shift.
class CompanySettings {
  const CompanySettings({
    this.lateCutoffMinute = 9 * 60 + 15,
    this.weekendDays = const <int>[DateTime.friday, DateTime.saturday],
    this.breakMinute = 15 * 60,
    this.shiftHours = 8,
  });

  factory CompanySettings.fromMap(Map<String, dynamic> d) => CompanySettings(
    lateCutoffMinute: (d['lateCutoffMinute'] as num?)?.toInt() ?? 555,
    weekendDays:
        (d['weekendDays'] as List<dynamic>?)
            ?.map((dynamic e) => (e as num).toInt())
            .toList() ??
        const <int>[DateTime.friday, DateTime.saturday],
    breakMinute: (d['breakMinute'] as num?)?.toInt() ?? 900,
    shiftHours: (d['shiftHours'] as num?)?.toInt() ?? 8,
  );

  /// Minutes after midnight; a later check-in is late.
  final int lateCutoffMinute;

  /// DateTime.monday..sunday values.
  final List<int> weekendDays;
  final int breakMinute;
  final int shiftHours;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'lateCutoffMinute': lateCutoffMinute,
    'weekendDays': weekendDays,
    'breakMinute': breakMinute,
    'shiftHours': shiftHours,
  };
}

/// Current logout code of one employee (admin only).
class LogoutCode {
  const LogoutCode({required this.code, required this.expiresAt});

  final String code;
  final DateTime expiresAt;
}

/// Thrown when sign-in works but the account has no employee profile.
class NoProfileException implements Exception {}

/// Thrown when the account is linked to a different phone.
class DeviceMismatchException implements Exception {}

/// Thrown when the logout code is wrong or expired.
class BadLogoutCodeException implements Exception {}

/// Firebase-backed store: auth session, employees, leaves and attendance.
///
/// Firestore layout:
///   users/{uid}            name, role, email, isAdmin
///   leaves/{id}            uid, employeeName, days, reason, submittedAt, status
///   attendance/{uid_date}  uid, date (yyyy-MM-dd), month (yyyy-MM),
///                          checkIn, lat, lng, distance, breakAt, checkOut
///   settings/office        lat, lng, radiusMeters
/// Counts (present, absent, late) for one employee's month of check-ins.
typedef MonthlyCounter = (int, int, int) Function(List<DateTime> checkIns);

class AdminStore extends ChangeNotifier {
  AdminStore._();

  static final AdminStore instance = AdminStore._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  EmployeeRecord? _currentUser;
  List<EmployeeRecord> _employees = <EmployeeRecord>[];
  List<SickLeaveRequestRecord> _leaveRequests = <SickLeaveRequestRecord>[];
  Map<String, AttendanceRecord> _todayAttendance = <String, AttendanceRecord>{};
  Map<String, LogoutCode> _logoutCodes = <String, LogoutCode>{};
  List<String> _resetRequests = <String>[];
  bool _codesLoaded = false;
  CompanySettings _company = const CompanySettings();
  final List<StreamSubscription<dynamic>> _subs =
      <StreamSubscription<dynamic>>[];

  EmployeeRecord? get currentUser => _currentUser;

  List<EmployeeRecord> get employees =>
      List<EmployeeRecord>.unmodifiable(_employees);

  /// Admin: every request. Employee: only their own.
  List<SickLeaveRequestRecord> get leaveRequests =>
      List<SickLeaveRequestRecord>.unmodifiable(_leaveRequests);

  /// Admin only: today's records keyed by employee uid.
  Map<String, AttendanceRecord> get todayAttendance =>
      Map<String, AttendanceRecord>.unmodifiable(_todayAttendance);

  /// Admin only: each employee's current logout code.
  Map<String, LogoutCode> get logoutCodes =>
      Map<String, LogoutCode>.unmodifiable(_logoutCodes);

  /// Admin only: emails of people who asked for a password reset.
  List<String> get resetRequests => List<String>.unmodifiable(_resetRequests);

  /// Work rules; defaults until loaded.
  CompanySettings get company => _company;

  // ---------- Session ----------

  /// Restores a saved session. Returns null when nobody is signed in.
  Future<EmployeeRecord?> restoreSession() async {
    if (_auth.currentUser == null) {
      return null;
    }
    try {
      return await _loadProfileAndListen();
    } on NoProfileException {
      await signOut();
      return null;
    }
  }

  Future<EmployeeRecord> signIn({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
    try {
      return await _loadProfileAndListen();
    } on NoProfileException {
      await signOut();
      rethrow;
    }
  }

  Future<void> signOut() async {
    for (final StreamSubscription<dynamic> sub in _subs) {
      await sub.cancel();
    }
    _subs.clear();
    _currentUser = null;
    _employees = <EmployeeRecord>[];
    _leaveRequests = <SickLeaveRequestRecord>[];
    _todayAttendance = <String, AttendanceRecord>{};
    _logoutCodes = <String, LogoutCode>{};
    _resetRequests = <String>[];
    _codesLoaded = false;
    await _auth.signOut();
    notifyListeners();
  }

  Future<EmployeeRecord> _loadProfileAndListen() async {
    final String uid = _auth.currentUser!.uid;
    final DocumentSnapshot<Map<String, dynamic>> doc = await _db
        .collection('users')
        .doc(uid)
        .get();
    if (!doc.exists) {
      throw NoProfileException();
    }
    EmployeeRecord me = EmployeeRecord.fromDoc(doc);
    if (!me.isAdmin) {
      me = await _bindDevice(me);
    }
    _currentUser = me;
    final Map<String, dynamic>? company = (await _companyRef.get()).data();
    if (company != null) _company = CompanySettings.fromMap(company);

    Query<Map<String, dynamic>> leaves = _db.collection('leaves');
    if (!me.isAdmin) {
      leaves = leaves.where('uid', isEqualTo: uid);
    }
    _subs.add(
      leaves.snapshots().listen((QuerySnapshot<Map<String, dynamic>> snap) {
        final List<SickLeaveRequestRecord> next = snap.docs
            .map(SickLeaveRequestRecord.fromDoc)
            .toList();
        if (!me.isAdmin) _alertDecidedLeaves(next);
        _leaveRequests = next
          ..sort(
            (SickLeaveRequestRecord a, SickLeaveRequestRecord b) =>
                b.submittedAt.compareTo(a.submittedAt),
          );
        notifyListeners();
      }),
    );

    if (me.isAdmin) {
      _subs.add(
        _db.collection('users').snapshots().listen((
          QuerySnapshot<Map<String, dynamic>> snap,
        ) {
          _employees = snap.docs.map(EmployeeRecord.fromDoc).toList()
            ..sort(
              (EmployeeRecord a, EmployeeRecord b) => a.name.compareTo(b.name),
            );
          notifyListeners();
          unawaited(refreshLogoutCodes().catchError((Object _) {}));
        }),
      );
      _subs.add(
        _db.collection('logoutCodes').snapshots().listen((
          QuerySnapshot<Map<String, dynamic>> snap,
        ) {
          _codesLoaded = true;
          _logoutCodes = <String, LogoutCode>{
            for (final QueryDocumentSnapshot<Map<String, dynamic>> d
                in snap.docs)
              d.id: LogoutCode(
                code: d.data()['code'] as String? ?? '',
                expiresAt:
                    (d.data()['expiresAt'] as Timestamp?)?.toDate() ??
                    DateTime(2000),
              ),
          };
          notifyListeners();
          unawaited(refreshLogoutCodes().catchError((Object _) {}));
        }),
      );
      _subs.add(
        _db.collection('resetRequests').snapshots().listen((
          QuerySnapshot<Map<String, dynamic>> snap,
        ) {
          _resetRequests = snap.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> d) => d.id)
              .toList();
          notifyListeners();
        }),
      );
      // shortcut: "today" is fixed at sign-in; reopen the app on a new day.
      _subs.add(
        _db
            .collection('attendance')
            .where('date', isEqualTo: dateKey(DateTime.now()))
            .snapshots()
            .listen((QuerySnapshot<Map<String, dynamic>> snap) {
              _todayAttendance = <String, AttendanceRecord>{
                for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                    in snap.docs)
                  doc.data()['uid'] as String: AttendanceRecord.fromMap(
                    doc.data(),
                  ),
              };
              notifyListeners();
            }),
      );
    }
    notifyListeners();
    return me;
  }

  // ---------- Employees (admin) ----------

  /// Creates the login account and the employee profile.
  ///
  /// Uses a second Firebase app so the admin stays signed in;
  /// createUserWithEmailAndPassword signs in as the new user otherwise.
  Future<void> addEmployee({
    required String name,
    required String role,
    required String email,
    required String password,
  }) async {
    final FirebaseApp secondary =
        Firebase.apps.any((FirebaseApp a) => a.name == 'employee-creator')
        ? Firebase.app('employee-creator')
        : await Firebase.initializeApp(
            name: 'employee-creator',
            options: Firebase.app().options,
          );
    final FirebaseAuth secondaryAuth = FirebaseAuth.instanceFor(app: secondary);
    final UserCredential cred = await secondaryAuth
        .createUserWithEmailAndPassword(email: email, password: password);
    await secondaryAuth.signOut();

    final WriteBatch batch = _db.batch()
      ..set(_db.collection('users').doc(cred.user!.uid), <String, dynamic>{
        'name': name,
        'role': role,
        'email': email,
        'isAdmin': false,
        'mustChangePassword': true,
      })
      // Lets the rules accept "forgot password" only for real employees.
      ..set(
        _db.collection('employeeEmails').doc(email.trim().toLowerCase()),
        <String, dynamic>{'uid': cred.user!.uid},
      );
    await batch.commit();
  }

  /// Removes the profile, which blocks all data access under the rules.
  // shortcut: the Firebase Auth account stays; delete it in the console or
  // add a Cloud Function (Blaze plan) when full cleanup is needed.
  Future<void> deleteEmployee(String id) async {
    if (id == _currentUser?.id) {
      return;
    }
    final String? email = _employees
        .where((EmployeeRecord e) => e.id == id)
        .map((EmployeeRecord e) => e.email.trim().toLowerCase())
        .firstOrNull;
    await _db.collection('users').doc(id).delete();
    await _db.collection('logoutCodes').doc(id).delete();
    if (email != null) {
      await _db.collection('employeeEmails').doc(email).delete();
    }
  }

  /// Unlinks the employee's phone so they can sign in on a new one.
  Future<void> resetDevice(String id) => _db.collection('users').doc(id).update(
    <String, dynamic>{'deviceId': FieldValue.delete()},
  );

  // ---------- Device lock ----------

  static const String _installIdKey = 'install_id';

  /// Random secret made once per install. Clearing app data makes a new one,
  /// which then needs the admin to reset the phone link. Backups are off
  /// (AndroidManifest allowBackup=false) so it can't be copied off the phone.
  // shortcut: a rooted phone can still read it; App Check (Google Play) or a
  // Cloud Function (Blaze) is needed to close that.
  static Future<String> installId() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? id = prefs.getString(_installIdKey);
    if (id == null) {
      final Random r = Random.secure();
      id = List<String>.generate(
        16,
        (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await prefs.setString(_installIdKey, id);
    }
    return id;
  }

  static String _hashSecret(String secret) =>
      sha256.convert(utf8.encode(secret)).toString();

  /// First sign-in links the account to this phone; any other phone is refused.
  /// The profile only gets the hash, so reading it doesn't reveal the secret.
  Future<EmployeeRecord> _bindDevice(EmployeeRecord me) async {
    final String id = _hashSecret(await installId());
    if (me.deviceId == id) return me;
    if (me.deviceId != null) {
      await _auth.signOut();
      throw DeviceMismatchException();
    }
    await _db.collection('users').doc(me.id).update(<String, dynamic>{
      'deviceId': id,
    });
    return EmployeeRecord(
      id: me.id,
      name: me.name,
      role: me.role,
      email: me.email,
      deviceId: id,
      mustChangePassword: me.mustChangePassword,
    );
  }

  // ---------- Passwords ----------

  /// Replaces the temporary password. Firebase asks for the current one first.
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    final User user = _auth.currentUser!;
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: user.email!, password: current),
    );
    await user.updatePassword(next);
    final EmployeeRecord me = _currentUser!;
    if (me.mustChangePassword) {
      await _db.collection('users').doc(me.id).update(<String, dynamic>{
        'mustChangePassword': false,
      });
      _currentUser = EmployeeRecord(
        id: me.id,
        name: me.name,
        role: me.role,
        email: me.email,
        isAdmin: me.isAdmin,
        deviceId: me.deviceId,
      );
      notifyListeners();
    }
  }

  /// Anyone on the login screen can ask; only the admin can act on it.
  static Future<void> requestPasswordReset(String email) {
    final String key = email.trim().toLowerCase();
    return FirebaseFirestore.instance.collection('resetRequests').doc(key).set(
      <String, dynamic>{
        'email': key,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
  }

  /// Admin approved: Firebase emails a reset link to the account's inbox.
  // shortcut: on the free Spark plan the admin can't set the password
  // directly; that needs a Cloud Function (Blaze) with the Admin SDK.
  Future<void> approveReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
    await _db.collection('resetRequests').doc(email).delete();
  }

  Future<void> dismissReset(String email) =>
      _db.collection('resetRequests').doc(email).delete();

  // ---------- Logout codes ----------

  static const Duration logoutCodeLife = Duration(hours: 5);

  /// 8 digits: on the free plan failed tries can't be counted, so the code
  /// must be too big to guess within its 5 hours (90M options vs 90k).
  static const int logoutCodeDigits = 8;

  /// Admin: give every employee a fresh 8-digit code when theirs expired.
  // shortcut: codes rotate when the admin's app is open (free plan); a
  // scheduled Cloud Function would rotate them with nobody signed in.
  Future<void> refreshLogoutCodes() async {
    // Wait for the saved codes, or every code looks missing and gets replaced.
    if (_currentUser?.isAdmin != true || !_codesLoaded) return;
    final DateTime now = DateTime.now();
    final Random r = Random.secure();
    final WriteBatch batch = _db.batch();
    bool any = false;
    for (final EmployeeRecord e in _employees.where((e) => !e.isAdmin)) {
      final LogoutCode? c = _logoutCodes[e.id];
      if (c != null &&
          c.expiresAt.isAfter(now.add(const Duration(minutes: 1)))) {
        continue;
      }
      batch.set(_db.collection('logoutCodes').doc(e.id), <String, dynamic>{
        'code': (10000000 + r.nextInt(90000000)).toString(),
        'expiresAt': Timestamp.fromDate(now.add(logoutCodeLife)),
      });
      any = true;
    }
    if (any) await batch.commit();
  }

  /// Employee: the rules accept this write only with the right, unexpired
  /// code, so a successful write is the proof that logout is allowed.
  Future<void> signOutWithCode(String code) async {
    try {
      await _db.collection('logoutTickets').doc(_currentUser!.id).set(
        <String, dynamic>{'code': code, 'at': FieldValue.serverTimestamp()},
      );
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw BadLogoutCodeException();
      rethrow;
    }
    await signOut();
  }

  // ---------- Leave alerts ----------

  /// Local notification when a pending request gets accepted or rejected.
  // shortcut: only while the app runs; push to a closed app needs FCM +
  // a Cloud Function (Blaze).
  void _alertDecidedLeaves(List<SickLeaveRequestRecord> next) {
    final Map<String, LeaveRequestStatus> before = <String, LeaveRequestStatus>{
      for (final SickLeaveRequestRecord r in _leaveRequests) r.id: r.status,
    };
    for (final SickLeaveRequestRecord r in next) {
      if (before[r.id] == LeaveRequestStatus.pending &&
          r.status != LeaveRequestStatus.pending) {
        unawaited(
          NotificationService.instance
              .showLeaveDecision(
                accepted: r.status == LeaveRequestStatus.accepted,
                days: r.days,
              )
              .catchError((Object _) {}),
        );
      }
    }
  }

  // ---------- Company settings ----------

  DocumentReference<Map<String, dynamic>> get _companyRef =>
      _db.collection('settings').doc('company');

  Future<void> saveCompany(CompanySettings s) async {
    await _companyRef.set(s.toMap());
    _company = s;
    notifyListeners();
  }

  // ---------- Report ----------

  /// Admin: one CSV row per employee for a month.
  Future<String> monthReportCsv(
    int year,
    int month,
    MonthlyCounter count,
  ) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _db
        .collection('attendance')
        .where('month', isEqualTo: monthKey(year, month))
        .get();
    final Map<String, List<DateTime>> byUid = <String, List<DateTime>>{};
    for (final QueryDocumentSnapshot<Map<String, dynamic>> d in snap.docs) {
      final DateTime? t = (d.data()['checkIn'] as Timestamp?)?.toDate();
      if (t != null) {
        (byUid[d.data()['uid'] as String] ??= <DateTime>[]).add(t);
      }
    }
    String cell(String v) => '"${v.replaceAll('"', '""')}"';
    final StringBuffer csv = StringBuffer(
      'Name,Job title,Email,Present,Absent,Late\n',
    );
    for (final EmployeeRecord e in _employees.where((e) => !e.isAdmin)) {
      final (int present, int absent, int late) = count(
        byUid[e.id] ?? <DateTime>[],
      );
      csv.write(
        '${cell(e.name)},${cell(e.role)},${cell(e.email)},$present,$absent,$late\n',
      );
    }
    return csv.toString();
  }

  // ---------- Leaves ----------

  Future<void> addLeaveRequest({
    required int days,
    required String reason,
  }) async {
    final EmployeeRecord me = _currentUser!;
    await _db.collection('leaves').add(<String, dynamic>{
      'uid': me.id,
      'employeeName': me.name,
      'days': days,
      'reason': reason,
      'submittedAt': FieldValue.serverTimestamp(),
      'status': LeaveRequestStatus.pending.name,
    });
  }

  Future<void> updateLeaveRequestStatus({
    required String requestId,
    required LeaveRequestStatus status,
  }) {
    return _db.collection('leaves').doc(requestId).update(<String, dynamic>{
      'status': status.name,
    });
  }

  // ---------- Attendance ----------

  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String monthKey(int year, int month) =>
      '$year-${month.toString().padLeft(2, '0')}';

  DocumentReference<Map<String, dynamic>> _todayRef() => _db
      .collection('attendance')
      .doc('${_currentUser!.id}_${dateKey(DateTime.now())}');

  Future<AttendanceDay> loadToday() async {
    final Map<String, dynamic>? d = (await _todayRef().get()).data();
    if (d == null) {
      return const AttendanceDay();
    }
    return AttendanceDay(
      checkIn: (d['checkIn'] as Timestamp?)?.toDate(),
      breakAt: (d['breakAt'] as Timestamp?)?.toDate(),
      checkOut: (d['checkOut'] as Timestamp?)?.toDate(),
    );
  }

  /// Check-in time comes from the server clock, so the phone clock can't fake it.
  /// Where the phone was is saved for the admin to audit.
  /// The phone proves it is the linked one by writing its secret to a
  /// write-only doc in the same batch; the rules hash it and compare.
  Future<void> checkIn({
    required double lat,
    required double lng,
    required double distance,
  }) async {
    final DateTime now = DateTime.now();
    final DocumentReference<Map<String, dynamic>> today = _todayRef();
    final WriteBatch batch = _db.batch()
      ..set(today, <String, dynamic>{
        'uid': _currentUser!.id,
        'date': dateKey(now),
        'month': monthKey(now.year, now.month),
        'checkIn': FieldValue.serverTimestamp(),
        'lat': lat,
        'lng': lng,
        'distance': distance.round(),
      });
    if (_currentUser!.deviceId != null) {
      batch.set(_db.collection('deviceProofs').doc(today.id), <String, dynamic>{
        'uid': _currentUser!.id,
        'key': await installId(),
      });
    }
    await batch.commit();
  }

  // ---------- Office location ----------

  DocumentReference<Map<String, dynamic>> get _officeRef =>
      _db.collection('settings').doc('office');

  /// Null until an admin sets the office location.
  Future<OfficeLocation?> loadOffice() async {
    final Map<String, dynamic>? d = (await _officeRef.get()).data();
    if (d == null) {
      return null;
    }
    return OfficeLocation(
      lat: (d['lat'] as num).toDouble(),
      lng: (d['lng'] as num).toDouble(),
      radiusMeters: (d['radiusMeters'] as num).toDouble(),
    );
  }

  Future<void> saveOffice(OfficeLocation office) {
    return _officeRef.set(<String, dynamic>{
      'lat': office.lat,
      'lng': office.lng,
      'radiusMeters': office.radiusMeters,
    });
  }

  Future<void> checkOut() {
    return _todayRef().update(<String, dynamic>{
      'checkOut': FieldValue.serverTimestamp(),
    });
  }

  Future<void> recordBreak(DateTime at) {
    return _todayRef().update(<String, dynamic>{
      'breakAt': Timestamp.fromDate(at),
    });
  }

  /// The signed-in employee's attendance records for one month.
  Future<List<AttendanceRecord>> monthRecords(int year, int month) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _db
        .collection('attendance')
        .where('uid', isEqualTo: _currentUser!.id)
        .where('month', isEqualTo: monthKey(year, month))
        .get();
    return snap.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
              AttendanceRecord.fromMap(d.data()),
        )
        .toList();
  }
}
