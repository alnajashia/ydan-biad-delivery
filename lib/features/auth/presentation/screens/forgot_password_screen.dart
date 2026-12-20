import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/error_messages.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_lottie.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/repositories/auth_repository.dart';
import '../widgets/password_form_widgets.dart';
import '../widgets/retry_countdown.dart';

/// «نسيت كلمة المرور؟» — two steps on one screen:
/// 1. the phone number → POST /auth/forgot-password, the backend
///    texts an SMS reset code;
/// 2. the code + a new password (with confirmation, eye toggles)
///    → POST /auth/reset-password, then back to login to sign in
///    with the new password. No session is created here.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialPhone, this.repository});

  /// Prefilled from whatever was typed on the login screen.
  final String? initialPhone;

  /// Test seam; production resolves the repository from DI.
  final AuthRepository? repository;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with RetryCountdownMixin {
  final _formKey = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: widget.initialPhone ?? '');
  final _code = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _codeSent = false;
  bool _submitting = false;

  /// True once the new password was saved: the button goes back
  /// to grey behind the success dialog.
  bool _saved = false;
  String? _generalError;
  String? _infoMessage;

  /// Field errors by backend key (phone / code / new_password /
  /// new_password_confirmation), from local validation or the server.
  final Map<String, String> _fieldErrors = {};

  AuthRepository get _repository => widget.repository ?? sl<AuthRepository>();

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _clearFieldError(String field) {
    // Always rebuild: submit buttons are grey until their
    // required fields are filled, then orange.
    final hadError = _fieldErrors.remove(field) != null;
    setState(() {});
    if (hadError) _formKey.currentState?.validate();
  }

  bool get _canSendCode => _phone.text.trim().isNotEmpty;

  bool get _canReset =>
      !_saved &&
      _code.text.trim().isNotEmpty &&
      _newPassword.text.isNotEmpty &&
      _confirmPassword.text.isNotEmpty;

  void _showFailure(
    String message,
    Map<String, List<String>> fieldErrors, {
    int? retryAfterSeconds,
  }) {
    setState(() {
      _submitting = false;
      _fieldErrors
        ..clear()
        ..addEntries(
          fieldErrors.entries
              .where((e) => e.value.isNotEmpty)
              .map((e) => MapEntry(e.key, e.value.first)),
        );
      // The banner only repeats what the fields do not already say.
      _generalError = _fieldErrors.isEmpty ? message : null;
    });
    _formKey.currentState?.validate();
    // HTTP 429: count the backend's wait down live with the
    // submit button disabled and grey; at zero the stale
    // rate-limit banner clears and the button re-enables.
    startRetryCountdown(
      retryAfterSeconds,
      onFinished: () {
        if (mounted) setState(() => _generalError = null);
      },
    );
  }

  Future<void> _sendCode() async {
    if (_submitting || retryBlocked) return;
    final l10n = context.l10n;
    final phone = _phone.text.trim();
    final phoneError = phone.isEmpty
        ? l10n.phoneRequired
        : (AppValidators.normalizeYemeniPhone(phone) == null
              ? l10n.phoneInvalid
              : null);
    if (phoneError != null) {
      setState(() {
        _fieldErrors['phone'] = phoneError;
        _generalError = null;
      });
      _formKey.currentState?.validate();
      return;
    }
    setState(() {
      _submitting = true;
      _generalError = null;
      _fieldErrors.clear();
    });
    final result = await _repository.forgotPassword(phone: phone);
    if (!mounted) return;
    result.fold(
      (failure) => _showFailure(
        failure.message,
        failure.fieldErrors,
        retryAfterSeconds: failure.retryAfterSeconds,
      ),
      (message) {
        setState(() {
          _submitting = false;
          _codeSent = true;
          _infoMessage = message ?? l10n.resetCodeSent;
        });
      },
    );
  }

  Future<void> _resetPassword() async {
    if (_submitting || retryBlocked) return;
    final l10n = context.l10n;
    final code = _code.text.trim();
    final errors = <String, String>{};
    if (code.isEmpty) {
      errors['code'] = l10n.smsCodeRequired;
    } else if (!RegExp(r'^\d{4,8}$').hasMatch(code)) {
      errors['code'] = l10n.smsCodeInvalid;
    }
    if (_newPassword.text.isEmpty) {
      errors['new_password'] = l10n.newPasswordRequired;
    } else if (_newPassword.text.length < 8) {
      errors['new_password'] = l10n.newPasswordTooShort;
    }
    if (_confirmPassword.text.isEmpty) {
      errors['new_password_confirmation'] = l10n.confirmPasswordRequired;
    } else if (_confirmPassword.text != _newPassword.text) {
      errors['new_password_confirmation'] = l10n.passwordsDoNotMatch;
    }
    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors
          ..clear()
          ..addAll(errors);
        _generalError = null;
      });
      _formKey.currentState?.validate();
      return;
    }
    setState(() {
      _submitting = true;
      _generalError = null;
      _fieldErrors.clear();
    });
    final result = await _repository.resetPassword(
      phone: _phone.text.trim(),
      code: code,
      password: _newPassword.text,
    );
    if (!mounted) return;
    await result.fold(
      (failure) async => _showFailure(
        failure.message,
        failure.fieldErrors,
        retryAfterSeconds: failure.retryAfterSeconds,
      ),
      (message) async {
        setState(() {
          _submitting = false;
          _saved = true;
        });
        // Not awaited: the submit is done; the modal dialog owns
        // the screen now and the button must not stay in loading.
        unawaited(
          showPasswordSuccessAndPop(
            context,
            title: l10n.changePasswordTitle,
            message: message ?? l10n.passwordResetSuccess,
            okLabel: l10n.okButton,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.forgotPasswordTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.forgotPasswordHint,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                if (!_codeSent) ...[
                  AppTextField(
                    label: l10n.phoneLabel,
                    controller: _phone,
                    hint: l10n.phoneHint,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    prefixIcon: Icons.phone_outlined,
                    enabled: !_submitting,
                    validator: (_) => _fieldErrors['phone'],
                    onChanged: (_) => _clearFieldError('phone'),
                  ),
                  if (_generalError != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    PasswordMessageBanner(message: _generalError!),
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                  AppButton(
                    label: retryBlocked
                        ? ErrorMessages.retryAfter(retrySecondsLeft)
                        : l10n.sendCodeButton,
                    height: 52,
                    isLoading: _submitting,
                    onPressed: _submitting || retryBlocked || !_canSendCode
                        ? null
                        : _sendCode,
                  ),
                ] else ...[
                  const Center(
                    child: AppLottie(
                      asset: AppLottieAssets.phoneVerification,
                      size: 150,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_infoMessage != null) ...[
                    PasswordMessageBanner(
                      message: _infoMessage!,
                      isError: false,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 20),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _phone.text.trim(),
                          style: context.textTheme.titleSmall,
                        ),
                      ),
                      TextButton(
                        onPressed: _submitting
                            ? null
                            : () => setState(() {
                                _codeSent = false;
                                _infoMessage = null;
                                _generalError = null;
                                _fieldErrors.clear();
                              }),
                        child: Text(l10n.changePhoneNumber),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: l10n.smsCodeLabel,
                    controller: _code,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    prefixIcon: Icons.sms_outlined,
                    maxLength: 8,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    enabled: !_submitting,
                    validator: (_) => _fieldErrors['code'],
                    onChanged: (_) => _clearFieldError('code'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: l10n.newPasswordLabel,
                    controller: _newPassword,
                    hint: l10n.passwordHint,
                    // AppTextField adds the eye toggle itself.
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    prefixIcon: Icons.lock_outline,
                    enabled: !_submitting,
                    validator: (_) => _fieldErrors['new_password'],
                    onChanged: (_) => _clearFieldError('new_password'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: l10n.confirmPasswordLabel,
                    controller: _confirmPassword,
                    hint: l10n.passwordHint,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    prefixIcon: Icons.lock_outline,
                    enabled: !_submitting,
                    validator: (_) => _fieldErrors['new_password_confirmation'],
                    onChanged: (_) =>
                        _clearFieldError('new_password_confirmation'),
                  ),
                  if (_generalError != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    PasswordMessageBanner(message: _generalError!),
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                  AppButton(
                    label: retryBlocked
                        ? ErrorMessages.retryAfter(retrySecondsLeft)
                        : l10n.resetPasswordButton,
                    height: 52,
                    isLoading: _submitting,
                    onPressed: _submitting || retryBlocked || !_canReset
                        ? null
                        : _resetPassword,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _submitting || retryBlocked ? null : _sendCode,
                    child: Text(l10n.resendCodeButton),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
