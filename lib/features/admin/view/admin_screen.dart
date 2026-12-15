import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/data/admin_store.dart';
import '../../../core/localization/app_format.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/services/location_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ui.dart';
import '../../attendance/controller/attendance_controller.dart';
import '../../attendance/view/widgets/employee_sheets.dart' show showMonthSheet;
import '../../attendance/view/widgets/leaves_tab.dart' show leaveBadge;
import 'widgets/admin_dialogs.dart';

/// Admin dashboard: Today / Requests / Team tabs.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final AdminStore _store = AdminStore.instance;
  final TextEditingController _search = TextEditingController();
  int _tab = 0;
  LeaveRequestStatus? _filter;
  bool _newestFirst = true;
  OfficeLocation? _office;
  bool _officeLoaded = false;
  CompanySettings? _rules; // unsaved edits of the work rules
  int _reportMonth = DateTime.now().month;
  bool _exporting = false;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStore);
    _loadOffice();
    // Keeps code countdowns current and rotates codes that just expired.
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      setState(() {});
      unawaited(_store.refreshLogoutCodes().catchError((Object _) {}));
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _store.removeListener(_onStore);
    _search.dispose();
    super.dispose();
  }

  Future<void> _resetPhone(EmployeeRecord e) async {
    final bool ok = await confirmDialog(
      context,
      title: AppStrings.resetPhoneTitle(e.name),
      body: AppStrings.resetPhoneBody,
      confirm: AppStrings.resetPhone,
      cancel: AppStrings.cancel,
    );
    if (ok && await _run(() => _store.resetDevice(e.id)) && mounted) {
      _snack(Tone.success, AppStrings.phoneReset);
    }
  }

  Future<void> _approveReset(String email) async {
    if (await _run(() => _store.approveReset(email)) && mounted) {
      _snack(
        Tone.success,
        AppStrings.resetLinkSent,
        AppStrings.resetLinkSentBody(email),
      );
    }
  }

  Future<void> _saveRules() async {
    final CompanySettings? r = _rules;
    if (r == null) return;
    if (await _run(() => _store.saveCompany(r)) && mounted) {
      setState(() => _rules = null);
      _snack(Tone.success, AppStrings.rulesSaved);
    }
  }

  Future<void> _exportReport() async {
    final int year = DateTime.now().year;
    final int month = _reportMonth;
    setState(() => _exporting = true);
    try {
      final String csv = await _store.monthReportCsv(year, month, (
        List<DateTime> checkIns,
      ) {
        final MonthlyAttendanceStats s = AttendanceController.computeMonthStats(
          checkIns: checkIns,
          year: year,
          month: month,
          now: DateTime.now(),
        );
        return (s.present, s.absent, s.late);
      });
      final String name =
          'pg-sign-$year-${month.toString().padLeft(2, '0')}.csv';
      // BOM so Excel reads Arabic names as UTF-8.
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[
            XFile.fromData(
              utf8.encode('\uFEFF$csv'),
              mimeType: 'text/csv',
              name: name,
            ),
          ],
          fileNameOverrides: <String>[name],
          subject:
              '${AppStrings.monthlyReport} ${AppFormat.monthYear(month, year)}',
        ),
      );
    } catch (_) {
      if (mounted) _snack(Tone.danger, AppStrings.exportFailed);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  Future<void> _loadOffice() async {
    final OfficeLocation? office = await _store.loadOffice().catchError(
      (Object _) => null,
    );
    if (mounted) {
      setState(() {
        _office = office;
        _officeLoaded = true;
      });
    }
  }

  void _snack(Tone tone, String title, [String? body]) =>
      showAppSnack(context, tone: tone, title: title, body: body);

  Future<bool> _run(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } catch (_) {
      if (mounted) {
        _snack(Tone.danger, AppStrings.saveFailed, AppStrings.checkConnection);
      }
      return false;
    }
  }

  Future<void> _logout() async {
    final bool ok = await confirmDialog(
      context,
      title: AppStrings.logoutQuestion,
      body: AppStrings.logoutBody,
      confirm: AppStrings.logout,
      cancel: AppStrings.cancel,
    );
    if (!ok) return;
    await _store.signOut();
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.welcome, (Route<dynamic> _) => false);
  }

  Future<void> _updateAll(LeaveRequestStatus status) async {
    final List<SickLeaveRequestRecord> pending = _store.leaveRequests
        .where(
          (SickLeaveRequestRecord r) => r.status == LeaveRequestStatus.pending,
        )
        .toList();
    if (pending.isEmpty) {
      _snack(Tone.info, AppStrings.noPendingRequests);
      return;
    }
    bool ok = true;
    for (final SickLeaveRequestRecord r in pending) {
      ok &= await _run(
        () => _store.updateLeaveRequestStatus(requestId: r.id, status: status),
      );
    }
    if (ok && mounted) {
      _snack(Tone.success, AppStrings.allUpdated(pending.length));
    }
  }

  Future<void> _setOffice() async {
    final double? meters = await showSetOfficeDialog(
      context,
      _office?.radiusMeters ?? 150,
    );
    if (meters == null || !mounted) return;
    final Position? pos = await LocationService.instance
        .currentPosition()
        .catchError((Object _) => null);
    if (!mounted) return;
    if (pos == null) {
      _snack(
        Tone.warning,
        AppStrings.locationUnavailable,
        AppStrings.locationUnavailableBody,
      );
      return;
    }
    final OfficeLocation office = OfficeLocation(
      lat: pos.latitude,
      lng: pos.longitude,
      radiusMeters: meters,
    );
    if (await _run(() => _store.saveOffice(office)) && mounted) {
      setState(() => _office = office);
      _snack(
        Tone.success,
        AppStrings.officeSaved,
        AppStrings.officeSavedBody(meters.round()),
      );
    }
  }

  Future<void> _addEmployee() async {
    final bool added = await showAddEmployeeDialog(
      context,
      onSubmit: (String name, String role, String email, String password) =>
          _store.addEmployee(
            name: name,
            role: role,
            email: email,
            password: password,
          ),
    );
    if (added && mounted) {
      _snack(
        Tone.success,
        AppStrings.employeeAdded,
        AppStrings.employeeAddedBody,
      );
    }
  }

  Future<void> _delete(EmployeeRecord e) async {
    final bool ok = await confirmDialog(
      context,
      title: AppStrings.deleteName(e.name),
      body: AppStrings.deleteBody,
      confirm: AppStrings.delete,
      cancel: AppStrings.cancel,
      danger: true,
    );
    if (ok) await _run(() => _store.deleteEmployee(e.id));
  }

  int get _pendingCount => _store.leaveRequests
      .where(
        (SickLeaveRequestRecord r) => r.status == LeaveRequestStatus.pending,
      )
      .length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: <Widget>[
          HeroBox(
            admin: true,
            padding: const EdgeInsets.fromLTRB(24, 8, 16, 20),
            child: SafeArea(bottom: false, child: _hero()),
          ),
          Expanded(
            // Key per tab so each tab keeps its own scroll position.
            child: KeyedSubtree(
              key: ValueKey<int>(_tab),
              child: switch (_tab) {
                1 => _requestsTab(),
                2 => _teamTab(),
                _ => _todayTab(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero() {
    final List<(IconData, String, int?)> tabs = <(IconData, String, int?)>[
      (Icons.schedule_rounded, AppStrings.today, null),
      (Icons.add_box_outlined, AppStrings.requests, _pendingCount),
      (Icons.people_outline_rounded, AppStrings.team, null),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.shield_outlined,
                        color: AppColors.onHero,
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        AppStrings.adminConsole,
                        style: const TextStyle(
                          color: AppColors.onHero,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    AppStrings.dashboard,
                    style: const TextStyle(
                      color: AppColors.onHero,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            HeroIconButton(
              icon: Icons.logout_rounded,
              tooltip: AppStrings.logout,
              onPressed: _logout,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: context.pal.onHeroChip,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: <Widget>[
              for (int i = 0; i < tabs.length; i++)
                Expanded(child: _tabButton(i, tabs[i])),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tabButton(int i, (IconData, String, int?) t) {
    final AppColors p = context.pal;
    final bool on = i == _tab;
    final Color fg = on ? AppColors.heroInk : AppColors.onHero;
    return Semantics(
      selected: on,
      button: true,
      child: Material(
        color: on ? AppColors.onHero : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => setState(() => _tab = i),
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                // Narrow phones: drop the icon so the label fits.
                if (MediaQuery.sizeOf(context).width >= 400) ...<Widget>[
                  Icon(t.$1, size: 17, color: fg),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    t.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if ((t.$3 ?? 0) > 0) ...<Widget>[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      // Count chip: light = soft fill, dark = bright fill.
                      color: p.isDark ? p.warning : p.warningSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      AppFormat.n(t.$3!),
                      style: TextStyle(
                        color: p.isDark ? p.warningSoft : p.warning,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Today ----------

  Widget _todayTab() {
    final AppColors p = context.pal;
    final Map<String, AttendanceRecord> today = _store.todayAttendance;
    final List<EmployeeRecord> staff = _store.employees
        .where((EmployeeRecord e) => !e.isAdmin)
        .toList();
    int rank(EmployeeRecord e) {
      final DateTime? t = today[e.id]?.checkIn;
      return t == null ? 0 : (AttendanceController.isLate(t) ? 1 : 2);
    }

    staff.sort((EmployeeRecord a, EmployeeRecord b) => rank(a) - rank(b));
    final int present = staff.where((EmployeeRecord e) => rank(e) > 0).length;
    final int late = staff.where((EmployeeRecord e) => rank(e) == 1).length;
    final int pending = _pendingCount;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: <Widget>[
        if (pending > 0) ...<Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            decoration: BoxDecoration(
              gradient: p.soft,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.hourglass_empty_rounded, color: p.onPrimarySoft),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        AppStrings.needReview(pending),
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        AppStrings.waitingDecision,
                        style: TextStyle(color: p.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppButton(
                  label: AppStrings.review,
                  height: 48,
                  onPressed: () => setState(() {
                    _tab = 1;
                    _filter = LeaveRequestStatus.pending;
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        StatRow(
          tiles: <StatTile>[
            StatTile(
              label: AppStrings.present,
              value: AppFormat.n(present),
              icon: Icons.check_rounded,
            ),
            StatTile(
              label: AppStrings.late,
              value: AppFormat.n(late),
              icon: Icons.schedule_rounded,
            ),
            StatTile(
              label: AppStrings.notIn,
              value: AppFormat.n(staff.length - present),
              icon: Icons.remove_rounded,
              tone: Tone.danger,
              highlight: staff.length - present > 0,
            ),
          ],
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Column(
            children: <Widget>[
              SectionTitle(
                AppStrings.todaysAttendance,
                trailing: Text(
                  '${AppFormat.weekdayShort(DateTime.now())}, ${AppFormat.dayMonth(DateTime.now())}',
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
              ),
              const SizedBox(height: 6),
              if (staff.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    AppStrings.noStaffYet,
                    style: TextStyle(color: p.textSecondary),
                  ),
                ),
              for (int i = 0; i < staff.length; i++) ...<Widget>[
                if (i > 0) const Divider(),
                _attendanceRow(staff[i], today[staff[i].id]),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        _reportCard(),
      ],
    );
  }

  Widget _reportCard() {
    final AppColors p = context.pal;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionTitle(AppStrings.monthlyReport),
          const SizedBox(height: 4),
          Text(
            AppStrings.monthlyReportBody,
            style: TextStyle(color: p.textSecondary, fontSize: 13.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: AppButton(
                  label: AppFormat.monthYear(_reportMonth, DateTime.now().year),
                  icon: Icons.calendar_month_outlined,
                  kind: ButtonKind.outline,
                  height: 48,
                  onPressed: () async {
                    final int? m = await showMonthSheet(context, _reportMonth);
                    if (m != null) setState(() => _reportMonth = m);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: AppStrings.exportCsv,
                  icon: Icons.ios_share_rounded,
                  height: 48,
                  loading: _exporting,
                  onPressed: _exportReport,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _attendanceRow(EmployeeRecord e, AttendanceRecord? r) {
    final AppColors p = context.pal;
    final DateTime? inAt = r?.checkIn;
    final bool isLate = inAt != null && AttendanceController.isLate(inAt);
    final (IconData icon, String status, Tone tone) = inAt == null
        ? (Icons.remove_rounded, AppStrings.notIn, Tone.danger)
        : isLate
        ? (Icons.schedule_rounded, AppStrings.late, Tone.neutral)
        : (Icons.check_rounded, AppStrings.present, Tone.neutral);
    final String sub = inAt == null
        ? AppStrings.hasNotCheckedIn
        : r!.checkOut == null
        ? AppStrings.inAt(AppFormat.time(inAt))
        : '${AppStrings.inAt(AppFormat.time(inAt))} · ${AppStrings.outAt(AppFormat.time(r.checkOut!))}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: p.bg(tone),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 20,
              color: tone == Tone.neutral ? p.textPrimary : p.fg(tone),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  e.name,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  sub,
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                status,
                style: TextStyle(
                  color: tone == Tone.neutral ? p.textPrimary : p.fg(tone),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (r?.distance != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.location_on_outlined,
                      size: 13,
                      color: p.textSecondary,
                    ),
                    Text(
                      AppFormat.distance(r!.distance!.toDouble()),
                      style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- Requests ----------

  Widget _requestsTab() {
    final AppColors p = context.pal;
    final List<SickLeaveRequestRecord> all = _store.leaveRequests;
    int count(LeaveRequestStatus? s) => s == null
        ? all.length
        : all.where((SickLeaveRequestRecord r) => r.status == s).length;
    final String q = _search.text.trim().toLowerCase();
    final List<SickLeaveRequestRecord> shown =
        all
            .where(
              (SickLeaveRequestRecord r) =>
                  (_filter == null || r.status == _filter) &&
                  (q.isEmpty ||
                      r.employeeName.toLowerCase().contains(q) ||
                      r.reason.toLowerCase().contains(q)),
            )
            .toList()
          ..sort(
            (SickLeaveRequestRecord a, SickLeaveRequestRecord b) => _newestFirst
                ? b.submittedAt.compareTo(a.submittedAt)
                : a.submittedAt.compareTo(b.submittedAt),
          );
    final List<(LeaveRequestStatus?, String)> filters =
        <(LeaveRequestStatus?, String)>[
          (null, AppStrings.all),
          (LeaveRequestStatus.pending, AppStrings.pending),
          (LeaveRequestStatus.accepted, AppStrings.accepted),
          (LeaveRequestStatus.rejected, AppStrings.rejected),
        ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: <Widget>[
        StatRow(
          tiles: <StatTile>[
            StatTile(
              label: AppStrings.requests,
              value: AppFormat.n(count(null)),
              icon: Icons.inbox_outlined,
            ),
            StatTile(
              label: AppStrings.pending,
              value: AppFormat.n(count(LeaveRequestStatus.pending)),
              icon: Icons.hourglass_empty_rounded,
            ),
            StatTile(
              label: AppStrings.accepted,
              value: AppFormat.n(count(LeaveRequestStatus.accepted)),
              icon: Icons.check_circle_outline_rounded,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: AppStrings.searchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton(
              tooltip:
                  '${AppStrings.sortLabel}: ${_newestFirst ? AppStrings.newestFirst : AppStrings.oldestFirst}',
              onPressed: () => setState(() => _newestFirst = !_newestFirst),
              icon: Icon(
                _newestFirst
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
              ),
              style: IconButton.styleFrom(
                minimumSize: const Size(56, 56),
                backgroundColor: p.surface,
                side: BorderSide(color: p.borderStrong),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              for (final (LeaveRequestStatus?, String) f in filters)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: FilterChip(
                    label: Text('${f.$2} ${AppFormat.n(count(f.$1))}'),
                    selected: _filter == f.$1,
                    showCheckmark: true,
                    shape: const StadiumBorder(),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() => _filter = f.$1),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: AppButton(
                label: AppStrings.acceptAll,
                icon: Icons.check_rounded,
                kind: ButtonKind.tonal,
                onPressed: count(LeaveRequestStatus.pending) == 0
                    ? null
                    : () => _updateAll(LeaveRequestStatus.accepted),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                label: AppStrings.rejectAll,
                icon: Icons.close_rounded,
                kind: ButtonKind.danger,
                onPressed: count(LeaveRequestStatus.pending) == 0
                    ? null
                    : () => _updateAll(LeaveRequestStatus.rejected),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (shown.isEmpty)
          EmptyState(
            icon: Icons.inbox_outlined,
            title: AppStrings.noRequestsTitle,
            body: AppStrings.noRequestsBody,
          ),
        for (final SickLeaveRequestRecord r in shown) ...<Widget>[
          _requestCard(r),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _requestCard(SickLeaveRequestRecord r) {
    final AppColors p = context.pal;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              InitialAvatar(name: r.employeeName, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      r.employeeName,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${AppFormat.dayMonth(r.submittedAt)} · ${AppFormat.time(r.submittedAt)}',
                      style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              leaveBadge(r.status),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: p.textPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                AppStrings.days(r.days),
                style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(r.reason, style: TextStyle(color: p.textPrimary, fontSize: 15)),
          if (r.status == LeaveRequestStatus.pending) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: AppButton(
                    label: AppStrings.reject,
                    icon: Icons.close_rounded,
                    kind: ButtonKind.danger,
                    height: 48,
                    onPressed: () => _run(
                      () => _store.updateLeaveRequestStatus(
                        requestId: r.id,
                        status: LeaveRequestStatus.rejected,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: AppStrings.accept,
                    icon: Icons.check_rounded,
                    height: 48,
                    onPressed: () => _run(
                      () => _store.updateLeaveRequestStatus(
                        requestId: r.id,
                        status: LeaveRequestStatus.accepted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ---------- Team ----------

  Widget _teamTab() {
    final AppColors p = context.pal;
    final List<EmployeeRecord> team = _store.employees;
    final String? me = _store.currentUser?.id;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: <Widget>[
        if (_store.resetRequests.isNotEmpty) ...<Widget>[
          _resetRequestsCard(),
          const SizedBox(height: 14),
        ],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: p.grad,
                      boxShadow: <BoxShadow>[p.glowShadow],
                    ),
                    child: const Icon(
                      Icons.apartment_rounded,
                      color: AppColors.onGrad,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          AppStrings.officeArea,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          !_officeLoaded
                              ? '…'
                              : _office == null
                              ? AppStrings.officeNotSetYet
                              : AppStrings.officeRadiusInfo(
                                  _office!.radiusMeters.round(),
                                ),
                          style: TextStyle(
                            color: _office == null && _officeLoaded
                                ? p.danger
                                : p.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AppButton(
                label: AppStrings.setOfficeHere,
                icon: Icons.my_location_rounded,
                kind: ButtonKind.outline,
                onPressed: _setOffice,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _rulesCard(),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
          child: Column(
            children: <Widget>[
              SectionTitle(
                AppStrings.teamCount(team.length),
                trailing: SizedBox(
                  width: 110,
                  child: AppButton(
                    label: AppStrings.add,
                    icon: Icons.person_add_alt_1_outlined,
                    kind: ButtonKind.tonal,
                    height: 48,
                    onPressed: _addEmployee,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              for (int i = 0; i < team.length; i++) ...<Widget>[
                if (i > 0) const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: <Widget>[
                      InitialAvatar(name: team[i].name, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              team[i].name,
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              team[i].role,
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            if (!team[i].isAdmin) _codeAndPhone(team[i]),
                          ],
                        ),
                      ),
                      if (!team[i].isAdmin && team[i].deviceId != null)
                        IconButton(
                          tooltip: '${AppStrings.resetPhone}: ${team[i].name}',
                          onPressed: () => _resetPhone(team[i]),
                          icon: Icon(
                            Icons.phonelink_erase_rounded,
                            color: p.textSecondary,
                          ),
                          style: IconButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                      if (team[i].id == me)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: StatusBadge(
                            label: AppStrings.you,
                            icon: Icons.shield_outlined,
                            tone: Tone.primary,
                          ),
                        )
                      else
                        IconButton(
                          tooltip:
                              '${AppStrings.deleteEmployee}: ${team[i].name}',
                          onPressed: () => _delete(team[i]),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: p.danger,
                          ),
                          style: IconButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Admin-only line under an employee: logout code + phone link state.
  Widget _codeAndPhone(EmployeeRecord e) {
    final AppColors p = context.pal;
    final LogoutCode? c = _store.logoutCodes[e.id];
    final Duration left = c == null
        ? Duration.zero
        : c.expiresAt.difference(DateTime.now());
    final TextStyle small = TextStyle(color: p.textSecondary, fontSize: 12.5);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 10,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          if (c != null && !left.isNegative)
            Semantics(
              label: '${AppStrings.logoutCodeTitle} ${c.code}',
              // Wrap, not Row: next to the reset-phone button the row is
              // too narrow on 360 dp phones, so "expires in" moves down.
              child: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Icon(Icons.pin_outlined, size: 15, color: p.textPrimary),
                  Text(
                    c.code,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  Text(AppStrings.codeExpiresIn(left), style: small),
                ],
              ),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                e.deviceId == null
                    ? Icons.phonelink_off_rounded
                    : Icons.smartphone_rounded,
                size: 15,
                color: p.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                e.deviceId == null
                    ? AppStrings.phoneNotLinked
                    : AppStrings.phoneLinked,
                style: small,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resetRequestsCard() {
    final AppColors p = context.pal;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionTitle(AppStrings.resetRequestsTitle),
          for (final String email in _store.resetRequests)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              // Email on its own line: the admin must see the whole address.
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(Icons.lock_reset_rounded, color: p.textSecondary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          email,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      TextButton(
                        onPressed: () => _run(() => _store.dismissReset(email)),
                        child: Text(AppStrings.dismiss),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: AppButton(
                          label: AppStrings.sendResetLink,
                          height: 48,
                          onPressed: () => _approveReset(email),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _rulesCard() {
    final AppColors p = context.pal;
    final CompanySettings r = _rules ?? _store.company;
    String clock(int m) =>
        AppFormat.time(DateTime(2000, 1, 1, m ~/ 60, m % 60));
    Future<int?> pickTime(int current) async {
      final TimeOfDay? t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      );
      return t == null ? null : t.hour * 60 + t.minute;
    }

    CompanySettings copy({
      int? late,
      List<int>? weekend,
      int? breakAt,
      int? shift,
    }) => CompanySettings(
      lateCutoffMinute: late ?? r.lateCutoffMinute,
      weekendDays: weekend ?? r.weekendDays,
      breakMinute: breakAt ?? r.breakMinute,
      shiftHours: shift ?? r.shiftHours,
    );

    Widget row(String label, String value, VoidCallback onTap) => ListTile(
      contentPadding: EdgeInsets.zero,
      minTileHeight: 52,
      title: Text(label, style: TextStyle(color: p.textPrimary)),
      trailing: Text(
        value,
        style: TextStyle(
          color: p.primary,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
      onTap: onTap,
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionTitle(AppStrings.workRules),
          row(AppStrings.lateAfter, clock(r.lateCutoffMinute), () async {
            final int? m = await pickTime(r.lateCutoffMinute);
            if (m != null) setState(() => _rules = copy(late: m));
          }),
          row(AppStrings.breakTimeLabel, clock(r.breakMinute), () async {
            final int? m = await pickTime(r.breakMinute);
            if (m != null) setState(() => _rules = copy(breakAt: m));
          }),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  AppStrings.shiftLength,
                  style: TextStyle(color: p.textPrimary),
                ),
              ),
              IconButton(
                tooltip: '-1',
                onPressed: r.shiftHours > 1
                    ? () =>
                          setState(() => _rules = copy(shift: r.shiftHours - 1))
                    : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              Text(
                AppStrings.hoursN(r.shiftHours),
                style: TextStyle(color: p.primary, fontWeight: FontWeight.w700),
              ),
              IconButton(
                tooltip: '+1',
                onPressed: r.shiftHours < 16
                    ? () =>
                          setState(() => _rules = copy(shift: r.shiftHours + 1))
                    : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(AppStrings.weekendLabel, style: TextStyle(color: p.textPrimary)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (int d = DateTime.monday; d <= DateTime.sunday; d++)
                FilterChip(
                  // 1 Jan 2024 was a Monday, so day d of that week has weekday d.
                  label: Text(AppFormat.weekdayShort(DateTime(2024, 1, d))),
                  selected: r.weekendDays.contains(d),
                  showCheckmark: true,
                  shape: const StadiumBorder(),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (bool on) => setState(
                    () => _rules = copy(
                      weekend: on
                          ? (<int>[...r.weekendDays, d]..sort())
                          : r.weekendDays.where((int x) => x != d).toList(),
                    ),
                  ),
                ),
            ],
          ),
          if (_rules != null) ...<Widget>[
            const SizedBox(height: 12),
            AppButton(label: AppStrings.save, onPressed: _saveRules),
          ],
        ],
      ),
    );
  }
}
