import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/widgets/ui.dart';

typedef AddEmployeeSubmit =
    Future<void> Function(
      String name,
      String role,
      String email,
      String password,
    );

/// Returns true when the employee was created.
Future<bool> showAddEmployeeDialog(
  BuildContext context, {
  required AddEmployeeSubmit onSubmit,
}) async =>
    await showAppDialog<bool>(
      context,
      dismissible: false,
      builder: (_) => _AddEmployeeDialog(onSubmit: onSubmit),
    ) ??
    false;

class _AddEmployeeDialog extends StatefulWidget {
  const _AddEmployeeDialog({required this.onSubmit});

  final AddEmployeeSubmit onSubmit;

  @override
  State<_AddEmployeeDialog> createState() => _AddEmployeeDialogState();
}

class _AddEmployeeDialogState extends State<_AddEmployeeDialog> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _role = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  String? _nameError, _roleError, _emailError, _passwordError, _submitError;
  bool _saving = false;
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String name = _name.text.trim();
    final String role = _role.text.trim();
    final String email = _email.text.trim();
    final String password = _password.text;
    setState(() {
      _nameError = name.isEmpty ? AppStrings.requiredField : null;
      _roleError = role.isEmpty ? AppStrings.requiredField : null;
      _emailError = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
          ? null
          : AppStrings.validEmail;
      _passwordError = password.length < 6 ? AppStrings.passwordMin6 : null;
      _submitError = null;
    });
    if (<String?>[
      _nameError,
      _roleError,
      _emailError,
      _passwordError,
    ].any((String? e) => e != null)) {
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSubmit(name, role, email, password);
    } on FirebaseAuthException catch (e) {
      setState(() {
        _saving = false;
        if (e.code == 'email-already-in-use') {
          _emailError = AppStrings.emailInUse;
        } else {
          _submitError = AppStrings.checkConnection;
        }
      });
      return;
    } catch (_) {
      setState(() {
        _saving = false;
        _submitError = AppStrings.checkConnection;
      });
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogFrame(
      icon: Icons.person_add_alt_1_outlined,
      title: AppStrings.addEmployee,
      body: AutofillGroup(
        child: Column(
          children: <Widget>[
            LabeledField(
              label: AppStrings.fullName,
              controller: _name,
              icon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              errorText: _nameError,
            ),
            const SizedBox(height: 12),
            LabeledField(
              label: AppStrings.jobTitle,
              controller: _role,
              icon: Icons.badge_outlined,
              textInputAction: TextInputAction.next,
              errorText: _roleError,
            ),
            const SizedBox(height: 12),
            LabeledField(
              label: AppStrings.email,
              controller: _email,
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              errorText: _emailError,
            ),
            const SizedBox(height: 12),
            LabeledField(
              label: AppStrings.tempPassword,
              controller: _password,
              icon: Icons.lock_outline_rounded,
              obscure: _obscure,
              onToggleObscure: () => setState(() => _obscure = !_obscure),
              errorText: _passwordError,
              helper: AppStrings.atLeast6,
              onSubmitted: (_) => _submit(),
            ),
            if (_submitError != null) ...<Widget>[
              const SizedBox(height: 12),
              MessageBanner(
                tone: Tone.danger,
                title: AppStrings.saveFailed,
                body: _submitError,
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(AppStrings.cancel),
        ),
        SizedBox(
          width: 170,
          child: AppButton(
            label: _saving ? AppStrings.pleaseWait : AppStrings.addEmployee,
            loading: _saving,
            onPressed: _submit,
          ),
        ),
      ],
    );
  }
}

/// Asks for the radius in meters (20 to 5000). Null when cancelled.
Future<double?> showSetOfficeDialog(BuildContext context, double initial) =>
    showAppDialog<double>(
      context,
      builder: (_) => _SetOfficeDialog(initial: initial),
    );

class _SetOfficeDialog extends StatefulWidget {
  const _SetOfficeDialog({required this.initial});

  final double initial;

  @override
  State<_SetOfficeDialog> createState() => _SetOfficeDialogState();
}

class _SetOfficeDialogState extends State<_SetOfficeDialog> {
  late final TextEditingController _radius = TextEditingController(
    text: '${widget.initial.round()}',
  );
  String? _error;

  @override
  void dispose() {
    _radius.dispose();
    super.dispose();
  }

  void _submit() {
    final double? v = double.tryParse(_radius.text.trim());
    if (v == null || v < 20 || v > 5000) {
      setState(() => _error = AppStrings.radiusRange);
      return;
    }
    Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogFrame(
      icon: Icons.location_on_outlined,
      title: AppStrings.setOfficeHere,
      subtitle: AppStrings.setOfficeBody,
      body: LabeledField(
        label: AppStrings.radiusLabel,
        controller: _radius,
        icon: Icons.near_me_outlined,
        keyboardType: TextInputType.number,
        errorText: _error,
        helper: AppStrings.radiusRange,
        onSubmitted: (_) => _submit(),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppStrings.cancel),
        ),
        SizedBox(
          width: 140,
          child: AppButton(
            label: AppStrings.continueText,
            height: 48,
            onPressed: _submit,
          ),
        ),
      ],
    );
  }
}
