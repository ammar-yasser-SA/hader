import 'package:flutter/material.dart';

import '../../../../core/data/admin_store.dart';
import '../../../../core/localization/app_format.dart';
import '../../../../core/localization/app_language_controller.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_controller.dart';
import '../../../../core/widgets/ui.dart';
import '../../controller/attendance_controller.dart';
import '../../model/attendance_model.dart';
import 'employee_sheets.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key, required this.data, required this.onMonth});

  final AttendanceModel data;
  final ValueChanged<int> onMonth;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _newestFirst = true;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final AttendanceModel d = widget.data;
    final DateTime now = DateTime.now();
    final List<DateTime> days = <DateTime>[
      for (int day = 1; day <= DateTime(now.year, d.month + 1, 0).day; day++)
        if (!DateTime(now.year, d.month, day).isAfter(now))
          DateTime(now.year, d.month, day),
    ];
    if (_newestFirst) {
      days.setAll(0, days.reversed.toList());
    }
    final Map<int, AttendanceRecord> byDay = <int, AttendanceRecord>{
      for (final AttendanceRecord r in d.monthRecords)
        if (r.checkIn != null) r.checkIn!.day: r,
    };

    return SafeArea(
      // Lists stop at the status bar instead of scrolling under its icons.
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: <Widget>[
          HeroBox(
            radius: BorderRadius.circular(24),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: <Widget>[
                InitialAvatar(name: d.userName, size: 60, onHero: true),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        d.userName,
                        style: const TextStyle(
                          color: AppColors.onHero,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        d.userRole,
                        style: TextStyle(
                          color: AppColors.onHero2,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        d.userEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.onHero2,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Side by side needs ~400 dp; narrow phones stack the two tiles.
          if (MediaQuery.sizeOf(context).width >= 400)
            Row(
              children: <Widget>[
                Expanded(child: _darkModeTile(p)),
                const SizedBox(width: 10),
                Expanded(child: _languageTile(p)),
              ],
            )
          else ...<Widget>[
            _darkModeTile(p),
            const SizedBox(height: 10),
            _languageTile(p),
          ],
          const SizedBox(height: 10),
          AppButton(
            label: AppStrings.changePassword,
            icon: Icons.password_rounded,
            kind: ButtonKind.outline,
            onPressed: () async {
              if (await showChangePasswordDialog(context) && context.mounted) {
                showAppSnack(
                  context,
                  tone: Tone.success,
                  title: AppStrings.passwordChanged,
                );
              }
            },
          ),
          const SizedBox(height: 22),
          SectionTitle(AppStrings.monthlyRecord),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              _roundButton(
                p,
                Icons.chevron_left_rounded,
                AppStrings.previousMonth,
                d.month > 1 ? () => widget.onMonth(d.month - 1) : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final int? m = await showMonthSheet(context, d.month);
                    if (m != null) widget.onMonth(m);
                  },
                  icon: const Icon(Icons.calendar_month_outlined, size: 20),
                  label: Text(
                    AppFormat.monthYear(d.month, now.year),
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(backgroundColor: p.surface),
                ),
              ),
              const SizedBox(width: 8),
              _roundButton(
                p,
                Icons.chevron_right_rounded,
                AppStrings.nextMonth,
                d.month < now.month ? () => widget.onMonth(d.month + 1) : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          StatRow(
            tiles: <StatTile>[
              StatTile(
                label: AppStrings.present,
                value: d.present == null ? '–' : AppFormat.n(d.present!),
                icon: Icons.check_rounded,
              ),
              StatTile(
                label: AppStrings.absent,
                value: d.absent == null ? '–' : AppFormat.n(d.absent!),
                icon: Icons.close_rounded,
                tone: Tone.danger,
                highlight: (d.absent ?? 0) > 0,
              ),
              StatTile(
                label: AppStrings.late,
                value: d.late == null ? '–' : AppFormat.n(d.late!),
                icon: Icons.schedule_rounded,
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Column(
              children: <Widget>[
                SectionTitle(
                  AppStrings.dailyRecord,
                  trailing: TextButton(
                    onPressed: () =>
                        setState(() => _newestFirst = !_newestFirst),
                    child: Text(
                      _newestFirst
                          ? AppStrings.newestFirst
                          : AppStrings.oldestFirst,
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
                ),
                if (days.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      AppStrings.noDaysYet,
                      style: TextStyle(color: p.textSecondary),
                    ),
                  ),
                for (int i = 0; i < days.length; i++) ...<Widget>[
                  if (i > 0) const Divider(),
                  _DayRow(day: days[i], record: byDay[days[i].day], now: now),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundButton(
    AppColors p,
    IconData icon,
    String tooltip,
    VoidCallback? onTap,
  ) => IconButton(
    tooltip: tooltip,
    onPressed: onTap,
    icon: Icon(icon),
    style: IconButton.styleFrom(
      minimumSize: const Size(52, 52),
      backgroundColor: p.surface,
      side: BorderSide(color: p.border),
    ),
  );

  Widget _darkModeTile(AppColors p) {
    final bool dark = AppThemeController.instance.isDark;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
        decoration: p.card(radius: 16),
        child: Row(
          children: <Widget>[
            Icon(Icons.dark_mode_outlined, size: 20, color: p.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    AppStrings.darkMode,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    dark ? AppStrings.on : AppStrings.off,
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            Switch(
              value: dark,
              onChanged: (_) => AppThemeController.instance.toggle(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _languageTile(AppColors p) {
    final AppLanguageMode mode = AppLanguageController.instance.mode;
    final String current = switch (mode) {
      AppLanguageMode.device => AppStrings.deviceLanguage,
      AppLanguageMode.arabic => 'العربية',
      AppLanguageMode.english => 'English',
    };
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showLanguageSheet(context),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          decoration: p.card(radius: 16),
          child: Row(
            children: <Widget>[
              Icon(Icons.language_rounded, size: 20, color: p.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      AppStrings.language,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      current,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: p.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.day, required this.record, required this.now});

  final DateTime day;
  final AttendanceRecord? record;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final AttendanceRecord? r = record;
    final bool isToday =
        day.year == now.year && day.month == now.month && day.day == now.day;
    final bool weekend = AttendanceController.isWeekend(day);

    final Widget badge;
    final String main;
    String? sub;
    bool? tookBreak;
    if (r != null) {
      final DateTime inAt = r.checkIn!;
      main =
          '${AppFormat.time(inAt)} → ${r.checkOut == null ? '—' : AppFormat.time(r.checkOut!)}';
      sub = r.checkOut == null
          ? (isToday ? AppStrings.inProgress : AppStrings.noCheckOut)
          : AppFormat.hoursMinutes(r.checkOut!.difference(inAt));
      tookBreak = r.breakAt != null;
      badge = AttendanceController.isLate(inAt)
          ? StatusBadge(
              label: AppStrings.lateBy(AttendanceController.lateMinutes(inAt)),
              icon: Icons.schedule_rounded,
            )
          : StatusBadge(label: AppStrings.onTime, icon: Icons.check_rounded);
    } else if (weekend) {
      main = AppStrings.weekend;
      badge = StatusBadge(label: AppStrings.dayOff, icon: Icons.remove_rounded);
    } else if (isToday) {
      main = AppStrings.noCheckIn;
      badge = StatusBadge(
        label: AppStrings.notYet,
        icon: Icons.hourglass_empty_rounded,
      );
    } else {
      main = AppStrings.noCheckIn;
      badge = StatusBadge(
        label: AppStrings.absent,
        icon: Icons.cancel_outlined,
        tone: Tone.danger,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: <Widget>[
          Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: isToday ? null : p.surfaceAlt,
              gradient: isToday ? p.grad : null,
              boxShadow: isToday ? <BoxShadow>[p.glowShadow] : null,
            ),
            child: Column(
              children: <Widget>[
                Text(
                  AppFormat.weekdayShort(day),
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11,
                    color: isToday ? AppColors.onGrad : p.textSecondary,
                  ),
                ),
                Text(
                  AppFormat.n(day.day),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isToday ? AppColors.onGrad : p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  main,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: r == null ? FontWeight.w500 : FontWeight.w700,
                  ),
                ),
                if (sub != null)
                  Wrap(
                    spacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        sub,
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.coffee_outlined,
                            size: 14,
                            color: p.textSecondary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            tookBreak!
                                ? AppStrings.breakLabel
                                : AppStrings.noBreak,
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          badge,
        ],
      ),
    );
  }
}
