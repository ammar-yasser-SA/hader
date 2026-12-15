import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/data/admin_store.dart';

import '../../../../core/localization/app_format.dart';
import '../../../../core/localization/app_language_controller.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ui.dart';

class SickLeaveRequestData {
  const SickLeaveRequestData({required this.days, required this.reason});

  final int days;
  final String reason;
}

Future<SickLeaveRequestData?> showSickLeaveDialog(BuildContext context) =>
    showAppDialog<SickLeaveRequestData>(
      context,
      builder: (_) => const _SickLeaveDialog(),
    );

class _SickLeaveDialog extends StatefulWidget {
  const _SickLeaveDialog();

  @override
  State<_SickLeaveDialog> createState() => _SickLeaveDialogState();
}

class _SickLeaveDialogState extends State<_SickLeaveDialog> {
  // State owns the controllers, so they outlive the closing animation.
  final TextEditingController _days = TextEditingController(text: '1');
  final TextEditingController _reason = TextEditingController();
  String? _daysError;
  String? _reasonError;

  @override
  void dispose() {
    _days.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final int? days = int.tryParse(_days.text.trim());
    final String reason = _reason.text.trim();
    setState(() {
      _daysError = days == null || days < 1 || days > 60
          ? AppStrings.enterValidDays
          : null;
      _reasonError = reason.isEmpty ? AppStrings.enterReason : null;
    });
    if (_daysError == null && _reasonError == null) {
      Navigator.of(
        context,
      ).pop(SickLeaveRequestData(days: days!, reason: reason));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final int? selected = int.tryParse(_days.text.trim());
    return AppDialogFrame(
      icon: Icons.add_box_outlined,
      title: AppStrings.sickLeaveRequest,
      subtitle: AppStrings.tellUsHowLong,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            AppStrings.numberOfDays,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final int d in <int>[1, 2, 3, 5])
                ChoiceChip(
                  label: Text(AppFormat.n(d)),
                  selected: selected == d,
                  showCheckmark: true,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  shape: const StadiumBorder(),
                  onSelected: (_) => setState(() {
                    _days.text = '$d';
                    _daysError = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 10),
          LabeledField(
            controller: _days,
            icon: Icons.calendar_today_outlined,
            keyboardType: TextInputType.number,
            errorText: _daysError,
            helper: AppStrings.daysRange,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: AppStrings.reasonLabel,
            controller: _reason,
            hint: AppStrings.reasonHint,
            maxLines: 3,
            maxLength: 500,
            errorText: _reasonError,
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppStrings.cancel),
        ),
        SizedBox(
          width: 130,
          child: AppButton(
            label: AppStrings.submit,
            height: 48,
            onPressed: _submit,
          ),
        ),
      ],
    );
  }
}

/// Device / Arabic / English picker with large radio rows.
Future<void> showLanguageSheet(BuildContext context) async {
  final AppLanguageMode? picked = await showModalBottomSheet<AppLanguageMode>(
    context: context,
    builder: (BuildContext ctx) {
      final AppColors p = ctx.pal;
      final AppLanguageMode current = AppLanguageController.instance.mode;
      Widget row(AppLanguageMode m, String title, String sub) {
        final bool on = m == current;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: on ? p.primarySoft : p.surfaceAlt,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: on ? p.primary : Colors.transparent),
            ),
            child: RadioListTile<AppLanguageMode>(
              value: m,
              // ignore: deprecated_member_use
              groupValue: current,
              // ignore: deprecated_member_use
              onChanged: (AppLanguageMode? v) => Navigator.of(ctx).pop(v),
              title: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(sub),
              secondary: on
                  ? Icon(Icons.check_rounded, color: p.primary)
                  : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        );
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                AppStrings.chooseLanguage,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              row(
                AppLanguageMode.device,
                AppStrings.deviceLanguage,
                AppStrings.followsPhone,
              ),
              row(AppLanguageMode.arabic, 'العربية', 'Arabic'),
              row(AppLanguageMode.english, 'English', 'English'),
            ],
          ),
        ),
      );
    },
  );
  if (picked != null) {
    await AppLanguageController.instance.setMode(picked);
  }
}

/// Month list for the current year, up to this month.
Future<int?> showMonthSheet(BuildContext context, int current) {
  final int now = DateTime.now().month;
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (BuildContext ctx) {
      final AppColors p = ctx.pal;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            children: <Widget>[
              for (int m = now; m >= 1; m--)
                ListTile(
                  minTileHeight: 52,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  selected: m == current,
                  selectedTileColor: p.primarySoft,
                  title: Text(AppFormat.monthYear(m, DateTime.now().year)),
                  trailing: m == current
                      ? Icon(Icons.check_rounded, color: p.primary)
                      : null,
                  onTap: () => Navigator.of(ctx).pop(m),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Asks for the admin's 8-digit code and signs out when it is right.
/// Returns true after a successful sign-out.
Future<bool> showLogoutCodeDialog(BuildContext context) async =>
    await showAppDialog<bool>(
      context,
      builder: (_) => const _LogoutCodeDialog(),
    ) ??
    false;

class _LogoutCodeDialog extends StatefulWidget {
  const _LogoutCodeDialog();

  @override
  State<_LogoutCodeDialog> createState() => _LogoutCodeDialogState();
}

class _LogoutCodeDialogState extends State<_LogoutCodeDialog> {
  final TextEditingController _code = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String code = _code.text.trim();
    if (code.length != AdminStore.logoutCodeDigits ||
        !RegExp(r'^[0-9]+$').hasMatch(code)) {
      setState(() => _error = AppStrings.enterAllDigits);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AdminStore.instance.signOutWithCode(code);
    } on BadLogoutCodeException {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = AppStrings.wrongCode;
        });
      }
      return;
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = AppStrings.checkConnection;
        });
      }
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogFrame(
      icon: Icons.lock_outline_rounded,
      title: AppStrings.logoutCodeTitle,
      subtitle: AppStrings.logoutCodeBody,
      body: LabeledField(
        label: AppStrings.codeLabel,
        controller: _code,
        hint: '12345678',
        icon: Icons.pin_outlined,
        keyboardType: TextInputType.number,
        maxLength: AdminStore.logoutCodeDigits,
        errorText: _error,
        onSubmitted: (_) => _submit(),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(AppStrings.cancel),
        ),
        SizedBox(
          width: 140,
          child: AppButton(
            label: AppStrings.logout,
            height: 48,
            loading: _busy,
            onPressed: _submit,
          ),
        ),
      ],
    );
  }
}

/// Change the password. [forced] = first sign-in with a temporary password:
/// no Cancel, and the dialog can't be dismissed.
Future<bool> showChangePasswordDialog(
  BuildContext context, {
  bool forced = false,
}) async =>
    await showAppDialog<bool>(
      context,
      dismissible: !forced,
      builder: (_) => _ChangePasswordDialog(forced: forced),
    ) ??
    false;

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.forced});

  final bool forced;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  String? _currentError, _nextError, _confirmError;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _currentError = _current.text.isEmpty ? AppStrings.requiredField : null;
      _nextError = _next.text.length < 6 ? AppStrings.passwordMin6 : null;
      _confirmError = _confirm.text != _next.text
          ? AppStrings.passwordsDontMatch
          : null;
    });
    if (_currentError != null || _nextError != null || _confirmError != null) {
      return;
    }
    setState(() => _busy = true);
    try {
      await AdminStore.instance.changePassword(
        current: _current.text,
        next: _next.text,
      );
    } on FirebaseAuthException catch (e) {
      setState(() {
        _busy = false;
        if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
          _currentError = AppStrings.wrongCurrentPassword;
        } else if (e.code == 'weak-password') {
          _nextError = AppStrings.passwordMin6;
        } else {
          _currentError = AppStrings.checkConnection;
        }
      });
      return;
    } catch (_) {
      setState(() {
        _busy = false;
        _currentError = AppStrings.checkConnection;
      });
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.forced,
      child: AppDialogFrame(
        icon: Icons.password_rounded,
        title: AppStrings.changePassword,
        subtitle: widget.forced ? AppStrings.changePasswordForced : null,
        body: AutofillGroup(
          child: Column(
            children: <Widget>[
              LabeledField(
                label: AppStrings.currentPassword,
                controller: _current,
                icon: Icons.lock_outline_rounded,
                obscure: true,
                errorText: _currentError,
              ),
              const SizedBox(height: 12),
              LabeledField(
                label: AppStrings.newPassword,
                controller: _next,
                icon: Icons.lock_reset_rounded,
                obscure: true,
                helper: AppStrings.atLeast6,
                errorText: _nextError,
                autofillHints: const <String>[AutofillHints.newPassword],
              ),
              const SizedBox(height: 12),
              LabeledField(
                label: AppStrings.confirmPassword,
                controller: _confirm,
                icon: Icons.lock_reset_rounded,
                obscure: true,
                errorText: _confirmError,
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          if (!widget.forced)
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(false),
              child: Text(AppStrings.cancel),
            ),
          SizedBox(
            width: 130,
            child: AppButton(
              label: AppStrings.save,
              height: 48,
              loading: _busy,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}
