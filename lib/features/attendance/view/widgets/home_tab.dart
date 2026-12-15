import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/data/admin_store.dart';
import '../../../../core/localization/app_format.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ui.dart';
import '../../controller/attendance_controller.dart';
import '../../model/attendance_model.dart';

/// Today's shift as the screen knows it.
class ShiftState {
  const ShiftState({this.checkInAt, this.breakAt, this.checkOutAt});

  final DateTime? checkInAt;
  final DateTime? breakAt;
  final DateTime? checkOutAt;

  bool get checkedIn => checkInAt != null;
  bool get checkedOut => checkOutAt != null;
}

class HomeTab extends StatelessWidget {
  const HomeTab({
    super.key,
    required this.data,
    required this.shift,
    required this.checkingIn,
    required this.notificationsOn,
    required this.onCheckIn,
    required this.onCheckOut,
    required this.onRefresh,
    required this.onNotifications,
    required this.onLogout,
  });

  final AttendanceModel data;
  final ShiftState shift;
  final bool checkingIn;
  final bool notificationsOn;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;
  final Future<void> Function() onRefresh;
  final VoidCallback onNotifications;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: <Widget>[
          Column(
            children: <Widget>[
              HeroBox(
                padding: const EdgeInsets.fromLTRB(24, 12, 16, 58),
                child: SafeArea(bottom: false, child: _header(context)),
              ),
              // Slides up over the hero. Hero and content share one Column so the
              // overlapping part stays tappable (a list would hit-test the hero first).
              Transform.translate(
                offset: const Offset(0, -34), // spec: card overlaps hero by 34
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: <Widget>[
                      _checkInCard(context),
                      const SizedBox(height: 14),
                      _TimeWorkedCard(shift: shift),
                      const SizedBox(height: 14),
                      _TimelineCard(shift: shift),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            InitialAvatar(name: data.userName, size: 46, onHero: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    data.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.onHero,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    data.userRole,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.onHero2, fontSize: 14),
                  ),
                ],
              ),
            ),
            HeroIconButton(
              icon: notificationsOn
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_none_rounded,
              tooltip: notificationsOn
                  ? AppStrings.notificationsOn
                  : AppStrings.notificationsOff,
              onPressed: onNotifications,
            ),
            const SizedBox(width: 8),
            HeroIconButton(
              icon: Icons.logout_rounded,
              tooltip: AppStrings.logout,
              onPressed: onLogout,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            const Icon(
              Icons.calendar_today_outlined,
              color: AppColors.onHero,
              size: 16,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                data.dateLabel,
                style: const TextStyle(
                  color: AppColors.onHero,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _checkInCard(BuildContext context) {
    final AppColors p = context.pal;
    final LocationCheck? loc = data.location;
    final bool inside = loc?.status == LocationStatus.inside;
    final bool canCheckIn = !shift.checkedIn && (inside || loc == null);
    final bool canCheckOut = shift.checkedIn && !shift.checkedOut;
    final (IconData hintIcon, String hint) = shift.checkedOut
        ? (
            Icons.task_alt_rounded,
            AppStrings.hintDone(
              AppFormat.time(shift.checkInAt!),
              AppFormat.time(shift.checkOutAt!),
            ),
          )
        : shift.checkedIn
        ? (
            Icons.verified_outlined,
            AppStrings.hintCheckedIn(AppFormat.time(shift.checkInAt!)),
          )
        : (loc != null && !inside)
        ? (Icons.info_outline_rounded, AppStrings.hintBlocked)
        : (Icons.verified_outlined, AppStrings.hintVerifyFirst);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LocationPanel(check: loc, onRetry: onRefresh),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                flex: canCheckOut
                    ? 4
                    : (canCheckIn ? 5 : 1), // active one gets more room
                child: AppButton(
                  label: checkingIn ? AppStrings.checking : AppStrings.checkIn,
                  icon: Icons.login_rounded,
                  loading: checkingIn,
                  kind: canCheckIn ? ButtonKind.filled : ButtonKind.outline,
                  onPressed: canCheckIn ? onCheckIn : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: canCheckOut ? 5 : (canCheckIn ? 4 : 1),
                child: AppButton(
                  label: AppStrings.checkOut,
                  icon: Icons.logout_rounded,
                  kind: canCheckOut ? ButtonKind.filled : ButtonKind.outline,
                  onPressed: canCheckOut ? onCheckOut : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(hintIcon, size: 16, color: p.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hint,
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Why check-in works or not: icon, title, one sentence, optional fix.
class LocationPanel extends StatelessWidget {
  const LocationPanel({super.key, required this.check, required this.onRetry});

  final LocationCheck? check;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final LocationCheck? c = check;
    final String r = c?.radiusMeters == null
        ? ''
        : AppFormat.distance(c!.radiusMeters!);
    final String d = c?.distanceMeters == null
        ? ''
        : AppFormat.distance(c!.distanceMeters!);
    final (
      IconData icon,
      String title,
      String body,
      Tone tone,
      String? action,
      Future<void> Function()? onAction,
    ) = switch (c?.status) {
      null => (
        Icons.my_location_rounded,
        AppStrings.findingLocation,
        AppStrings.findingLocationBody,
        Tone.primary,
        null,
        null,
      ),
      LocationStatus.inside => (
        Icons.location_on_outlined,
        AppStrings.insideArea,
        AppStrings.insideAreaBody(d, r),
        Tone.primary,
        null,
        null,
      ),
      LocationStatus.outside => (
        Icons.location_off_outlined,
        AppStrings.outsideArea,
        AppStrings.outsideAreaBody(d, r),
        Tone.danger,
        null,
        null,
      ),
      LocationStatus.serviceOff => (
        Icons.location_disabled_outlined,
        AppStrings.locationOff,
        AppStrings.locationOffBody,
        Tone.primary,
        AppStrings.turnOnLocation,
        () async {
          await Geolocator.openLocationSettings();
        },
      ),
      LocationStatus.denied => (
        Icons.lock_outline_rounded,
        AppStrings.permissionDenied,
        AppStrings.permissionDeniedBody,
        Tone.primary,
        AppStrings.openSettings,
        () async {
          await Geolocator.openAppSettings();
        },
      ),
      LocationStatus.mocked => (
        Icons.block_rounded,
        AppStrings.fakeGps,
        AppStrings.fakeGpsBody,
        Tone.danger,
        null,
        null,
      ),
      LocationStatus.noOffice => (
        Icons.apartment_rounded,
        AppStrings.officeNotSet,
        AppStrings.officeNotSetBody,
        Tone.info,
        null,
        null,
      ),
    };
    final bool danger = tone == Tone.danger;
    return Semantics(
      liveRegion: true,
      child: Material(
        color: p.bg(tone),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onRetry,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.surface,
                        shape: BoxShape.circle,
                      ),
                      child: c == null
                          ? Padding(
                              padding: const EdgeInsets.all(11),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: p.primary,
                              ),
                            )
                          : Icon(
                              icon,
                              size: 21,
                              color: danger ? p.danger : p.textPrimary,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            style: TextStyle(
                              color: danger ? p.danger : p.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            body,
                            style: TextStyle(
                              color: p.textPrimary.withValues(alpha: 0.8),
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (action != null)
                  TextButton(onPressed: onAction, child: Text(action)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Live timer; rebuilds itself every second only while the shift runs.
class _TimeWorkedCard extends StatefulWidget {
  const _TimeWorkedCard({required this.shift});

  final ShiftState shift;

  @override
  State<_TimeWorkedCard> createState() => _TimeWorkedCardState();
}

class _TimeWorkedCardState extends State<_TimeWorkedCard> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.shift.checkedIn && !widget.shift.checkedOut) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final ShiftState s = widget.shift;
    final Duration worked = s.checkInAt == null
        ? Duration.zero
        : (s.checkOutAt ?? DateTime.now()).difference(s.checkInAt!);
    final double progress = (worked.inSeconds / (_shiftHours * 3600)).clamp(
      0,
      1,
    );
    final (String status, IconData statusIcon) = s.checkedOut
        ? (AppStrings.shiftDone, Icons.task_alt_rounded)
        : s.checkedIn
        ? (AppStrings.shiftRunning, Icons.schedule_rounded)
        : (AppStrings.notStarted, Icons.schedule_rounded);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  AppStrings.timeWorked,
                  style: TextStyle(color: p.textSecondary, fontSize: 14),
                ),
              ),
              StatusBadge(label: status, icon: statusIcon),
            ],
          ),
          const SizedBox(height: 6),
          Semantics(
            label: '${AppStrings.timeWorked} ${AppFormat.clock(worked)}',
            excludeSemantics: true,
            child: Text(
              AppFormat.clock(worked),
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 40,
                fontWeight: FontWeight.w700,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              color: p.surfaceAlt,
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: p.gradProgress),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.checkedIn
                      ? AppStrings.shiftPercent((progress * 100).round())
                      : AppStrings.shiftNotStarted,
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
              ),
              if (s.checkedIn)
                Text(
                  AppStrings.hoursN(_shiftHours),
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _MiniTile(
                  icon: Icons.schedule_rounded,
                  label: AppStrings.workHours,
                  value: AppFormat.clock(worked),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniTile(
                  icon: Icons.coffee_outlined,
                  label: AppStrings.breakLabel,
                  value: AppFormat.time(s.breakAt ?? _breakTime()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniTile extends StatelessWidget {
  const _MiniTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: p.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
                Text(
                  value,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.shift});

  final ShiftState shift;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final DateTime? inAt = shift.checkInAt;
    final List<(IconData, String, String, DateTime?, String?)> rows =
        <(IconData, String, String, DateTime?, String?)>[
          (
            Icons.login_rounded,
            AppStrings.checkIn,
            inAt == null
                ? AppStrings.notYet
                : (AttendanceController.isLate(inAt)
                      ? AppStrings.lateBy(
                          AttendanceController.lateMinutes(inAt),
                        )
                      : AppStrings.onTime),
            inAt,
            null,
          ),
          (
            Icons.coffee_outlined,
            AppStrings.breakLabel,
            shift.breakAt == null ? AppStrings.breakSub : AppStrings.finished,
            shift.breakAt,
            AppFormat.time(_breakTime()),
          ),
          (
            Icons.logout_rounded,
            AppStrings.checkOut,
            shift.checkOutAt == null ? AppStrings.notYet : AppStrings.finished,
            shift.checkOutAt,
            null,
          ),
        ];
    final int done = rows.where((r) => r.$4 != null).length;

    return AppCard(
      child: Column(
        children: <Widget>[
          SectionTitle(
            AppStrings.todaysTimeline,
            trailing: Text(
              AppStrings.doneOf(done, 3),
              style: TextStyle(color: p.textSecondary, fontSize: 13),
            ),
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < rows.length; i++)
            _TimelineRow(
              icon: rows[i].$1,
              title: rows[i].$2,
              subtitle: rows[i].$3,
              done: rows[i].$4 != null,
              time: rows[i].$4 == null
                  ? (rows[i].$5 ?? '—')
                  : AppFormat.time(rows[i].$4!),
              last: i == rows.length - 1,
            ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.time,
    required this.last,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool done;
  final String time;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 34,
            child: Column(
              children: <Widget>[
                const SizedBox(height: 6),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: done ? p.grad : null,
                    border: done
                        ? null
                        : Border.all(color: p.borderStrong, width: 1.2),
                  ),
                  child: Icon(
                    icon,
                    size: 16,
                    color: done ? AppColors.onGrad : p.textSecondary,
                  ),
                ),
                if (!last)
                  Expanded(child: Container(width: 1.5, color: p.border)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(color: p.textSecondary, fontSize: 13),
                  ),
                  if (!last) const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              time,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

int get _shiftHours => AdminStore.instance.company.shiftHours;

/// Today's break time from the company work rules.
DateTime _breakTime() {
  final int m = AdminStore.instance.company.breakMinute;
  return DateTime(2000, 1, 1, m ~/ 60, m % 60);
}
