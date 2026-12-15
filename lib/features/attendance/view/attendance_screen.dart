import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/data/admin_store.dart';
import '../../../core/localization/app_format.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ui.dart';
import '../controller/attendance_controller.dart';
import '../model/attendance_model.dart';
import 'widgets/employee_sheets.dart';
import 'widgets/home_tab.dart';
import 'widgets/leaves_tab.dart';
import 'widgets/profile_tab.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late final AttendanceController _controller;
  int _selectedNavIndex = 0;
  bool _hasCheckedIn = false;
  bool _hasCheckedOut = false;
  bool _breakNotificationsEnabled = false;
  bool _isTogglingNotifications = false;
  bool _checkingIn = false;
  DateTime? _checkInAt;
  DateTime? _breakAt;
  DateTime? _checkOutAt;
  Timer? _breakWatcher;

  @override
  void initState() {
    super.initState();
    _controller = AttendanceController();
    _startBreakWatcher();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreNotificationState();
      _restoreToday();
      _refreshLocation();
    });
  }

  Future<LocationCheck> _refreshLocation() async {
    LocationCheck check;
    try {
      check = await LocationService.instance.checkAtOffice();
    } catch (_) {
      check = const LocationCheck(
        LocationStatus.denied,
      ); // GPS timeout or error.
    }
    _controller.setLocation(check);
    return check;
  }

  Future<void> _restoreToday() async {
    final AttendanceDay today;
    try {
      today = await AdminStore.instance.loadToday();
    } catch (_) {
      return;
    }
    if (!mounted || today.checkIn == null) {
      return;
    }
    final DateTime checkIn = today.checkIn!;
    final DateTime? checkOut = today.checkOut;
    setState(() {
      _hasCheckedIn = true;
      _checkInAt = checkIn;
      _breakAt = today.breakAt;
      _hasCheckedOut = checkOut != null;
      _checkOutAt = checkOut;
    });
  }

  void _showSaveFailed() =>
      _snack(Tone.danger, AppStrings.saveFailed, AppStrings.checkConnection);

  void _snack(Tone tone, String title, [String? body]) =>
      showAppSnack(context, tone: tone, title: title, body: body);

  @override
  void dispose() {
    _breakWatcher?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    _maybeResetShiftForNewDay();
    _controller.refresh();
    _recordBreakIfDue();
    await _refreshLocation();
  }

  Future<void> _handleCheckIn() async {
    _maybeResetShiftForNewDay();
    if (_hasCheckedIn || _checkingIn) {
      return;
    }
    setState(() => _checkingIn = true);
    try {
      final LocationCheck check = await _refreshLocation();
      if (!mounted) return;
      if (check.status != LocationStatus.inside) {
        _snack(Tone.danger, AppStrings.cannotCheckIn, AppStrings.hintBlocked);
        return;
      }
      await AdminStore.instance.checkIn(
        lat: check.position!.latitude,
        lng: check.position!.longitude,
        distance: check.distanceMeters!,
      );
    } catch (_) {
      if (mounted) _showSaveFailed();
      return;
    } finally {
      if (mounted) setState(() => _checkingIn = false);
    }
    if (!mounted) {
      return;
    }

    setState(() {
      _hasCheckedIn = true;
      _hasCheckedOut = false;
      _checkInAt = DateTime.now();
      _breakAt = null;
      _checkOutAt = null;
    });
    _recordBreakIfDue();
    unawaited(_syncBreakNotificationScheduleAfterCheckIn());
    unawaited(_controller.selectMonth(_controller.state.month));

    _snack(
      Tone.success,
      AppStrings.checkInSaved,
      AppStrings.youCheckedInAt(AppFormat.time(DateTime.now())),
    );
  }

  Future<void> _handleCheckOut() async {
    _maybeResetShiftForNewDay();
    if (!_hasCheckedIn || _hasCheckedOut) {
      return;
    }
    try {
      await AdminStore.instance.checkOut();
    } catch (_) {
      if (mounted) _showSaveFailed();
      return;
    }
    if (!mounted) {
      return;
    }

    final DateTime checkOutAt = DateTime.now();
    setState(() {
      _hasCheckedOut = true;
      _checkOutAt = checkOutAt;
    });
    unawaited(_controller.selectMonth(_controller.state.month));

    _snack(
      Tone.success,
      AppStrings.checkOutSaved,
      AppStrings.youCheckedOutAt(AppFormat.time(DateTime.now())),
    );
  }

  void _startBreakWatcher() {
    _maybeResetShiftForNewDay();
    _recordBreakIfDue();
    _breakWatcher?.cancel();
    _breakWatcher = Timer.periodic(const Duration(seconds: 30), (_) {
      _maybeResetShiftForNewDay();
      _recordBreakIfDue();
    });
  }

  void _maybeResetShiftForNewDay() {
    final DateTime now = DateTime.now();
    final DateTime? referenceDay = _checkInAt ?? _checkOutAt;
    if (referenceDay == null) {
      return;
    }
    if (_isSameCalendarDay(now, referenceDay)) {
      return;
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _hasCheckedIn = false;
      _hasCheckedOut = false;
      _checkInAt = null;
      _breakAt = null;
      _checkOutAt = null;
    });
  }

  bool _isSameCalendarDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _recordBreakIfDue() {
    if (!_hasCheckedIn || _hasCheckedOut || _breakAt != null) {
      return;
    }

    final DateTime now = DateTime.now();
    final DateTime? checkInAt = _checkInAt;
    if (checkInAt == null) {
      return;
    }
    final int breakMinute = AdminStore.instance.company.breakMinute;
    final DateTime breakTime = DateTime(
      now.year,
      now.month,
      now.day,
      breakMinute ~/ 60,
      breakMinute % 60,
    );

    if (checkInAt.isAfter(breakTime)) {
      return;
    }

    if (now.isAtSameMomentAs(breakTime) || now.isAfter(breakTime)) {
      if (!mounted) {
        return;
      }
      setState(() {
        _breakAt = breakTime;
      });
      // Best effort: the break is shown locally even if this write fails.
      unawaited(
        AdminStore.instance.recordBreak(breakTime).catchError((Object _) {}),
      );
    }
  }

  Future<void> _restoreNotificationState() async {
    final NotificationService notifications = NotificationService.instance;
    await notifications.initialize();

    final bool savedEnabled = await notifications
        .loadBreakNotificationEnabled();

    if (!mounted) {
      return;
    }

    setState(() {
      _breakNotificationsEnabled = savedEnabled;
    });
  }

  Future<void> _handleNotificationsTap() async {
    if (_isTogglingNotifications) {
      return;
    }
    setState(() {
      _isTogglingNotifications = true;
    });

    final bool nextState = !_breakNotificationsEnabled;
    final NotificationService notifications = NotificationService.instance;

    try {
      if (!nextState) {
        await notifications.cancelBreakNotification();
        await notifications.saveBreakNotificationEnabled(false);

        if (!mounted) {
          return;
        }
        setState(() {
          _breakNotificationsEnabled = false;
        });
        _snack(Tone.neutral, AppStrings.notifMuted);
        return;
      }

      bool granted = await notifications.requestPermission();
      if (!granted) {
        granted = await notifications.areNotificationsEnabled();
      }
      await notifications.savePermissionGranted(granted);

      if (!granted) {
        if (!mounted) {
          return;
        }
        _snack(Tone.warning, AppStrings.notifDenied, AppStrings.notifDeniedSub);
        return;
      }

      await notifications.saveBreakNotificationEnabled(true);

      if (!mounted) {
        return;
      }
      setState(() {
        _breakNotificationsEnabled = true;
      });

      if (!_hasCheckedIn) {
        await notifications.cancelBreakNotification();
        _snack(
          Tone.success,
          AppStrings.notifEnabled,
          AppStrings.notifEnabledSub,
        );
        return;
      }

      await notifications.scheduleDailyBreakNotification(
        hour: AdminStore.instance.company.breakMinute ~/ 60,
        minute: AdminStore.instance.company.breakMinute % 60,
        weekendDays: AdminStore.instance.company.weekendDays,
      );
      _snack(Tone.success, AppStrings.notifEnabled, AppStrings.notifEnabledSub);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _snack(Tone.danger, AppStrings.notifFailed);
    } finally {
      if (mounted) {
        setState(() {
          _isTogglingNotifications = false;
        });
      }
    }
  }

  Future<void> _syncBreakNotificationScheduleAfterCheckIn() async {
    if (!_breakNotificationsEnabled) {
      return;
    }

    final NotificationService notifications = NotificationService.instance;
    await notifications.initialize();
    final bool systemEnabled = await notifications.areNotificationsEnabled();
    if (!systemEnabled) {
      return;
    }

    await notifications.scheduleDailyBreakNotification(
      hour: AdminStore.instance.company.breakMinute ~/ 60,
      minute: AdminStore.instance.company.breakMinute % 60,
      weekendDays: AdminStore.instance.company.weekendDays,
    );
  }

  Future<void> _handleLogout() async {
    // Employees need the admin's 8-digit code, so nobody can log out and
    // check in on a friend's account. The admin logs out freely.
    final bool isAdmin = AdminStore.instance.currentUser?.isAdmin ?? false;
    final Future<bool> ask = isAdmin
        ? confirmDialog(
            context,
            title: AppStrings.logoutQuestion,
            body: AppStrings.logoutBody,
            confirm: AppStrings.logout,
            cancel: AppStrings.cancel,
          )
        : showLogoutCodeDialog(context);
    final bool loggedOut = await ask;
    if (!mounted || !loggedOut) {
      return;
    }

    if (isAdmin) await AdminStore.instance.signOut();
    if (!mounted) {
      return;
    }
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (Route<dynamic> route) => false);
  }

  Future<void> _showSickLeaveRequestDialog() async {
    final SickLeaveRequestData? request = await showSickLeaveDialog(context);
    if (!mounted || request == null) {
      return;
    }

    try {
      await AdminStore.instance.addLeaveRequest(
        days: request.days,
        reason: request.reason,
      );
    } catch (_) {
      if (mounted) _showSaveFailed();
      return;
    }
    if (!mounted) {
      return;
    }

    _snack(
      Tone.success,
      AppStrings.leaveRequestSent,
      AppStrings.leaveRequestSentSub,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: StreamBuilder<AttendanceModel>(
        stream: _controller.stream,
        initialData: _controller.state,
        builder: (BuildContext context, AsyncSnapshot<AttendanceModel> snap) {
          final AttendanceModel data = snap.data ?? _controller.state;
          return switch (_selectedNavIndex) {
            1 => LeavesTab(onNewRequest: _showSickLeaveRequestDialog),
            2 => ProfileTab(
              data: data,
              onMonth: (int m) => _controller.selectMonth(m),
            ),
            _ => HomeTab(
              data: data,
              shift: ShiftState(
                checkInAt: _checkInAt,
                breakAt: _breakAt,
                checkOutAt: _hasCheckedOut ? _checkOutAt : null,
              ),
              checkingIn: _checkingIn,
              notificationsOn: _breakNotificationsEnabled,
              onCheckIn: _handleCheckIn,
              onCheckOut: _handleCheckOut,
              onRefresh: _handleRefresh,
              onNotifications: _handleNotificationsTap,
              onLogout: _handleLogout,
            ),
          };
        },
      ),
      bottomNavigationBar: _FloatingNav(
        index: _selectedNavIndex,
        onSelected: (int i) => setState(() => _selectedNavIndex = i),
      ),
    );
  }
}

/// Floating pill navigation: Home, Leaves, Profile.
class _FloatingNav extends StatelessWidget {
  const _FloatingNav({required this.index, required this.onSelected});

  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final List<(IconData, String)> items = <(IconData, String)>[
      (Icons.home_outlined, AppStrings.home),
      (Icons.add_box_outlined, AppStrings.leaves),
      (Icons.person_outline_rounded, AppStrings.profile),
    ];
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        height: 68,
        padding: const EdgeInsets.all(6),
        decoration: p
            .card(radius: 28)
            .copyWith(boxShadow: <BoxShadow>[p.shadowLg]),
        // Ink needs a Material above the opaque bar, or the active pill paints
        // underneath it and disappears.
        child: Material(
          type: MaterialType.transparency,
          child: Row(
            children: <Widget>[
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    button: true,
                    label: items[i].$2,
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => onSelected(i),
                      child: Ink(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: i == index ? p.grad : null,
                          boxShadow: i == index
                              ? <BoxShadow>[p.glowShadow]
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              items[i].$1,
                              size: 24,
                              color: i == index
                                  ? AppColors.onGrad
                                  : p.textSecondary,
                            ),
                            Text(
                              items[i].$2,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: i == index
                                    ? AppColors.onGrad
                                    : p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
