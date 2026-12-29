import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../theme/presentation/cubit/locale_cubit.dart';
import '../../../theme/presentation/widgets/theme_mode_picker.dart';
import 'change_password_screen.dart';

/// «حسابي» — the signed-in courier's info (from GET /user via the
/// auth session), appearance + language settings, and logout.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthCubit>().currentUser;
    final theme = context.textTheme;
    return Scaffold(
      appBar: AppScreenHeader(
        title: l10n.profileTitle,
        decorativeIcon: Icons.person_outline,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (user != null) ...[
            Center(
              child: CircleAvatar(
                radius: 38,
                backgroundColor: context.primaryTint,
                child: Text(
                  user.initial,
                  style: theme.headlineMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              user.fullName,
              textAlign: TextAlign.center,
              style: theme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              user.phone,
              textAlign: TextAlign.center,
              style: theme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _InfoCard(
              rows: [
                (l10n.roleCourier, Icons.delivery_dining_outlined, null),
                (l10n.phoneLabel, Icons.phone_outlined, user.phone),
                (l10n.statusLabel, Icons.verified_outlined, l10n.activeStatus),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            // Personal data above is read-only (the administration
            // manages it); the password is the one thing the
            // courier may change himself.
            Container(
              decoration: BoxDecoration(
                color: context.colors.surfaceContainerLowest,
                borderRadius: AppRadius.borderLg,
                border: Border.all(color: context.colors.outline),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.lock_outline,
                  color: AppColors.primary,
                ),
                title: Text(l10n.changePasswordTitle, style: theme.titleSmall),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ChangePasswordScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
          Text(
            l10n.themeLabel,
            style: theme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.sm),
          const ThemeModePicker(),
          const SizedBox(height: AppSpacing.xl),
          Text(
            l10n.languageLabel,
            style: theme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.sm),
          BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) {
              return SegmentedButton<Locale>(
                segments: const [
                  ButtonSegment(value: Locale('ar'), label: Text('العربية')),
                  ButtonSegment(value: Locale('en'), label: Text('English')),
                ],
                selected: {locale},
                onSelectionChanged: (selection) =>
                    context.read<LocaleCubit>().setLocale(selection.first),
                showSelectedIcon: false,
              );
            },
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppButton(
            label: l10n.logoutButton,
            variant: AppButtonVariant.secondary,
            icon: Icons.logout,
            onPressed: () => context.read<AuthCubit>().logout(),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows});

  /// (label, icon, value?) rows.
  final List<(String, IconData, String?)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = context.textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLowest,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: context.colors.outline),
      ),
      child: Column(
        children: [
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  Icon(row.$2, color: AppColors.primary, size: 20),
                  const SizedBox(width: AppSpacing.md),
                  Text(row.$1, style: theme.titleSmall),
                  const Spacer(),
                  if (row.$3 != null)
                    Text(
                      row.$3!,
                      style: theme.bodyMedium?.copyWith(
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
