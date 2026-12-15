import 'package:flutter/material.dart';

import '../../../../core/data/admin_store.dart';
import '../../../../core/localization/app_format.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ui.dart';

/// Badge for a leave status: icon + word.
StatusBadge leaveBadge(LeaveRequestStatus s) => switch (s) {
  LeaveRequestStatus.pending => StatusBadge(
    label: AppStrings.pending,
    icon: Icons.hourglass_empty_rounded,
  ),
  LeaveRequestStatus.accepted => StatusBadge(
    label: AppStrings.accepted,
    icon: Icons.check_circle_outline_rounded,
    tone: Tone.success,
  ),
  LeaveRequestStatus.rejected => StatusBadge(
    label: AppStrings.rejected,
    icon: Icons.cancel_outlined,
    tone: Tone.danger,
  ),
};

class LeavesTab extends StatelessWidget {
  const LeavesTab({super.key, required this.onNewRequest});

  final VoidCallback onNewRequest;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final AdminStore store = AdminStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (BuildContext context, _) {
        // The store only loads the signed-in employee's own requests.
        final List<SickLeaveRequestRecord> list = store.leaveRequests;
        int count(LeaveRequestStatus s) =>
            list.where((SickLeaveRequestRecord r) => r.status == s).length;
        return SafeArea(
          // Lists stop at the status bar instead of scrolling under its icons.
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 120),
            children: <Widget>[
              Text(
                AppStrings.sickLeave,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                AppStrings.requestsCount(list.length),
                style: TextStyle(color: p.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 16),
              HeroBox(
                radius: BorderRadius.circular(24),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: context.pal.onHeroChip,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.add_box_outlined,
                            color: AppColors.onHero,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                AppStrings.notFeelingWell,
                                style: const TextStyle(
                                  color: AppColors.onHero,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                AppStrings.sendInTaps,
                                style: TextStyle(
                                  color: AppColors.onHero2,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    AppButton(
                      label: AppStrings.newSickLeaveRequest,
                      icon: Icons.add_rounded,
                      kind: ButtonKind.white,
                      onPressed: onNewRequest,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              StatRow(
                tiles: <StatTile>[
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
                  StatTile(
                    label: AppStrings.rejected,
                    value: AppFormat.n(count(LeaveRequestStatus.rejected)),
                    icon: Icons.cancel_outlined,
                    tone: Tone.danger,
                    highlight: count(LeaveRequestStatus.rejected) > 0,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SectionTitle(AppStrings.myRequests),
              const SizedBox(height: 10),
              if (list.isEmpty)
                EmptyState(
                  icon: Icons.inbox_outlined,
                  title: AppStrings.noLeaveTitle,
                  body: AppStrings.noLeaveBody,
                ),
              for (final SickLeaveRequestRecord r in list) ...<Widget>[
                _LeaveCard(request: r),
                const SizedBox(height: 10),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _LeaveCard extends StatelessWidget {
  const _LeaveCard({required this.request});

  final SickLeaveRequestRecord request;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final DateTime t = request.submittedAt;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: p.textPrimary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.days(request.days),
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              leaveBadge(request.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            request.reason,
            style: TextStyle(color: p.textPrimary, fontSize: 15),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Icon(Icons.schedule_rounded, size: 15, color: p.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  AppStrings.submittedAt(
                    '${AppFormat.shortDate(t)}, ${AppFormat.time(t)}',
                  ),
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
