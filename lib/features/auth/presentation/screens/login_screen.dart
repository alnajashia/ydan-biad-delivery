import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../cubit/auth_cubit.dart';
import 'forgot_password_screen.dart';

/// The courier login screen: phone + password against POST /login.
/// Courier accounts are created by the administration — there is no
/// self-registration in this app.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  String? _phoneError;
  String? _passwordError;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _login() {
    final l10n = context.l10n;
    setState(() {
      _phoneError = _phone.text.trim().isEmpty
          ? l10n.phoneRequired
          : (AppValidators.normalizeYemeniPhone(_phone.text) == null
                ? l10n.phoneInvalid
                : null);
      _passwordError = _password.text.isEmpty ? l10n.passwordRequired : null;
    });
    if (_phoneError != null || _passwordError != null) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final enteredPhone = _phone.text.trim();
    final enteredSecret = _password.text;
    context.read<AuthCubit>().login(
      phone: enteredPhone,
      password: enteredSecret,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        // Surface server-side field errors through the form validators.
        if (state is AuthUnauthenticated && state.fieldErrors.isNotEmpty) {
          _formKey.currentState?.validate();
        }
      },
      builder: (context, state) {
        final unauthenticated = state is AuthUnauthenticated
            ? state
            : const AuthUnauthenticated();
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: SvgPicture.asset(
                          'assets/images/logo_hands.svg',
                          width: 110,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        l10n.loginTitle,
                        textAlign: TextAlign.center,
                        style: context.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.loginSubtitle,
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      AppTextField(
                        label: l10n.phoneLabel,
                        controller: _phone,
                        hint: l10n.phoneHint,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        prefixIcon: Icons.phone_outlined,
                        validator: (_) =>
                            _phoneError ?? unauthenticated.errorFor('phone'),
                        onChanged: (_) {
                          context.read<AuthCubit>().clearLoginError();
                          if (_phoneError != null) {
                            setState(() => _phoneError = null);
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        label: l10n.passwordLabel,
                        controller: _password,
                        hint: l10n.passwordHint,
                        // AppTextField adds the eye toggle itself.
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        prefixIcon: Icons.lock_outline,
                        validator: (_) =>
                            _passwordError ??
                            unauthenticated.errorFor('password'),
                        onChanged: (_) {
                          context.read<AuthCubit>().clearLoginError();
                          if (_passwordError != null) {
                            setState(() => _passwordError = null);
                          }
                        },
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: unauthenticated.submitting
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ForgotPasswordScreen(
                                      initialPhone: _phone.text.trim(),
                                    ),
                                  ),
                                ),
                          child: Text(l10n.forgotPasswordLink),
                        ),
                      ),
                      if (unauthenticated.error != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: context.colors.errorContainer,
                            borderRadius: AppRadius.borderMd,
                          ),
                          child: Text(
                            unauthenticated.error!,
                            textAlign: TextAlign.center,
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: context.colors.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xxl),
                      // HTTP 429: the button stays disabled and
                      // grey, counting the backend's wait down
                      // live («حاول بعد X ثانية»), and
                      // re-enables exactly at zero.
                      AppButton(
                        label: unauthenticated.retryBlocked
                            ? ErrorMessages.retryAfter(
                                unauthenticated.retrySecondsLeft,
                              )
                            : l10n.loginButton,
                        height: 52,
                        isLoading: unauthenticated.submitting,
                        onPressed:
                            unauthenticated.submitting ||
                                unauthenticated.retryBlocked
                            ? null
                            : _login,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
