import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/data/admin_store.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/brand/hader_mark.dart';
import '../../../core/widgets/ui.dart';
import '../../attendance/view/widgets/employee_sheets.dart'
    show showChangePasswordDialog;

/// SharedPreferences key: false means sign out on next app start.
const String rememberMeKey = 'remember_me';

/// SharedPreferences key: true when the last login used the Admin button.
const String adminModeKey = 'admin_mode';

enum _LoginError { wrong, connection, noProfile, notAdmin, otherPhone }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _obscure = true;
  bool _rememberMe = true;
  bool _loading = false;
  bool? _adminMode;
  String? _emailError;
  String? _passwordError;
  _LoginError? _error;

  // Welcome screen passes true from the Admin button; the links below switch.
  bool get _admin =>
      _adminMode ??= ModalRoute.of(context)?.settings.arguments == true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    final String email = _email.text.trim();
    setState(() {
      _emailError = email.isEmpty
          ? AppStrings.emailRequired
          : (RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
                ? null
                : AppStrings.validEmail);
      _passwordError = _password.text.length < 6
          ? AppStrings.passwordMin6
          : null;
      _error = null;
    });
    if (_emailError != null || _passwordError != null) return;

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final bool adminMode = _admin;
    _LoginError? error;
    EmployeeRecord? me;
    try {
      me = await AdminStore.instance.signIn(
        email: email,
        password: _password.text,
      );
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(rememberMeKey, _rememberMe);
      await prefs.setBool(adminModeKey, adminMode);
      if (adminMode && !me.isAdmin) {
        await AdminStore.instance.signOut();
        me = null;
        error = _LoginError.notAdmin;
      }
    } on NoProfileException {
      error = _LoginError.noProfile;
    } on DeviceMismatchException {
      error = _LoginError.otherPhone;
    } on FirebaseAuthException catch (e) {
      error = e.code == 'network-request-failed'
          ? _LoginError.connection
          : _LoginError.wrong;
    } catch (_) {
      error = _LoginError.connection;
    }
    if (!mounted) return;
    if (me == null) {
      setState(() {
        _loading = false;
        _error = error;
      });
      return;
    }
    // A temporary password from the admin must be replaced before going on.
    if (me.mustChangePassword) {
      await showChangePasswordDialog(context, forced: true);
      if (!mounted) return;
    }
    Navigator.of(
      context,
    ).pushReplacementNamed(adminMode ? AppRoutes.admin : AppRoutes.attendance);
  }

  Future<void> _forgotPassword() async {
    final TextEditingController email = TextEditingController(
      text: _email.text.trim(),
    );
    final bool? sent = await showAppDialog<bool>(
      context,
      builder: (BuildContext ctx) => AppDialogFrame(
        icon: Icons.lock_reset_rounded,
        title: AppStrings.forgotTitle,
        subtitle: AppStrings.forgotBody,
        body: LabeledField(
          label: AppStrings.emailAddress,
          controller: email,
          hint: AppStrings.emailHint,
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppStrings.cancel),
          ),
          SizedBox(
            width: 160,
            child: AppButton(
              label: AppStrings.sendRequest,
              height: 48,
              onPressed: () {
                if (RegExp(
                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                ).hasMatch(email.text.trim())) {
                  Navigator.of(ctx).pop(true);
                }
              },
            ),
          ),
        ],
      ),
    );
    if (sent != true || !mounted) return;
    try {
      await AdminStore.requestPasswordReset(email.text);
    } catch (_) {
      // Already requested (the doc exists) is fine: the admin sees it once.
    }
    if (!mounted) return;
    showAppSnack(
      context,
      tone: Tone.success,
      title: AppStrings.resetRequestSent,
      body: AppStrings.resetRequestSentBody,
    );
  }

  void _switchMode() => setState(() {
    _adminMode = !_admin;
    _error = null;
  });

  Widget? _errorBanner() => switch (_error) {
    null => null,
    _LoginError.wrong => MessageBanner(
      tone: Tone.danger,
      title: AppStrings.loginFailedTitle,
      body: AppStrings.loginFailedBody,
    ),
    _LoginError.connection => MessageBanner(
      tone: Tone.danger,
      icon: Icons.wifi_off_rounded,
      title: AppStrings.noConnectionTitle,
      body: AppStrings.noConnectionBody,
    ),
    _LoginError.otherPhone => MessageBanner(
      tone: Tone.danger,
      icon: Icons.phonelink_lock_rounded,
      title: AppStrings.deviceMismatchTitle,
      body: AppStrings.deviceMismatchBody,
    ),
    _LoginError.noProfile => MessageBanner(
      tone: Tone.danger,
      title: AppStrings.noProfileTitle,
      body: AppStrings.noProfileBody,
    ),
    _LoginError.notAdmin => MessageBanner(
      tone: Tone.danger,
      title: AppStrings.adminOnlyTitle,
      body: AppStrings.adminOnlyBody,
      actionLabel: AppStrings.goToSignIn,
      onAction: _switchMode,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final bool admin = _admin;
    final Widget? banner = _errorBanner();
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: <Widget>[
          Column(
            children: <Widget>[
              HeroBox(
                admin: admin,
                radius: const BorderRadius.vertical(
                  bottom: Radius.circular(40),
                ),
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 72),
                child: SafeArea(bottom: false, child: _hero(admin)),
              ),
              // Slides up over the hero. Hero and content share one Column so the
              // overlapping part stays tappable (a list would hit-test the hero first).
              Transform.translate(
                offset: const Offset(0, -48), // spec: form overlaps hero by 48
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: AppCard(
                        padding: const EdgeInsets.all(20),
                        child: AutofillGroup(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              LabeledField(
                                label: AppStrings.emailAddress,
                                controller: _email,
                                hint: AppStrings.emailHint,
                                icon: Icons.mail_outline_rounded,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const <String>[
                                  AutofillHints.email,
                                ],
                                errorText: _emailError,
                              ),
                              const SizedBox(height: 16),
                              LabeledField(
                                label: AppStrings.password,
                                controller: _password,
                                hint: AppStrings.passwordHint,
                                icon: Icons.lock_outline_rounded,
                                obscure: _obscure,
                                onToggleObscure: () =>
                                    setState(() => _obscure = !_obscure),
                                textInputAction: TextInputAction.done,
                                autofillHints: const <String>[
                                  AutofillHints.password,
                                ],
                                errorText: _passwordError,
                                onSubmitted: (_) => _submit(),
                              ),
                              const SizedBox(height: 8),
                              CheckboxListTile(
                                value: _rememberMe,
                                onChanged: (bool? v) =>
                                    setState(() => _rememberMe = v ?? false),
                                title: Text(AppStrings.rememberMe),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                              ),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton(
                                  onPressed: _forgotPassword,
                                  child: Text(AppStrings.forgotPassword),
                                ),
                              ),
                              if (banner != null) ...<Widget>[
                                const SizedBox(height: 8),
                                banner,
                              ],
                              const SizedBox(height: 16),
                              AppButton(
                                label: _loading
                                    ? AppStrings.pleaseWait
                                    : (admin
                                          ? AppStrings.signInAsAdmin
                                          : AppStrings.signIn),
                                icon: admin ? Icons.shield_outlined : null,
                                loading: _loading,
                                height: 56,
                                onPressed: _submit,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          admin
                              ? AppStrings.notAnAdmin
                              : AppStrings.areYouAdmin,
                          style: TextStyle(color: p.textSecondary),
                        ),
                        TextButton(
                          onPressed: _switchMode,
                          child: Text(
                            admin
                                ? AppStrings.employeeSignIn
                                : AppStrings.adminSignIn,
                          ),
                        ),
                      ],
                    ),
                    Center(
                      child: Text(
                        AppStrings.footer,
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _hero(bool admin) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        HeroIconButton(
          icon: Directionality.of(context) == TextDirection.rtl
              ? Icons.arrow_forward_rounded
              : Icons.arrow_back_rounded,
          tooltip: AppStrings.back,
          onPressed: () =>
              Navigator.of(context).pushReplacementNamed(AppRoutes.welcome),
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (admin)
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: context.pal.onHeroChip,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: context.pal.onHeroChip, width: 1.5),
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.onHero,
                  size: 30,
                ),
              )
            else
              const HaderTile(
                size: 60,
                white: true,
                shadow: AppColors.logoShadowSm,
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (admin)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: context.pal.onHeroChip,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.shield_outlined,
                            color: AppColors.onHero,
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            AppStrings.adminConsole,
                            style: const TextStyle(
                              color: AppColors.onHero,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    admin ? AppStrings.adminSignIn : AppStrings.welcomeBack,
                    style: const TextStyle(
                      color: AppColors.onHero,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (!admin)
                    Text(
                      AppStrings.signInSubtitle,
                      style: TextStyle(
                        color: AppColors.onHero2,
                        fontSize: 14.5,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (admin) ...<Widget>[
          const SizedBox(height: 14),
          Text(
            AppStrings.adminSubtitle,
            style: TextStyle(color: AppColors.onHero2, fontSize: 14.5),
          ),
        ],
      ],
    );
  }
}
