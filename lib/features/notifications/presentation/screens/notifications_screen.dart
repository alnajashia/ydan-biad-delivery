import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/error_messages.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/app_states.dart';
import '../../domain/entities/app_notification.dart';
import '../cubit/notifications_cubit.dart';

/// «الإشعارات» — the courier's notification list with mark-read.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, this.cubit});

  /// Injectable for tests; defaults to the DI-registered cubit.
  final NotificationsCubit? cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => cubit ?? sl<NotificationsCubit>()
        ..load(),
      child: const _NotificationsView(),
    );
  }
}

class _NotificationsView extends StatelessWidget {
  const _NotificationsView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      // Both actions stay in the one header row, icon-only:
      // the old wide «تحديد الكل كمقروء» text button crowded
      // the centred title, so it shrinks to its icon + tooltip.
      appBar: AppScreenHeader(
        title: l10n.notificationsTitle,
        showBack: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث',
            onPressed: () => context.read<NotificationsCubit>().refresh(),
          ),
          BlocBuilder<NotificationsCubit, NotificationsState>(
            builder: (context, state) {
              final hasUnread =
                  state is NotificationsLoaded && state.unreadCount > 0;
              return IconButton(
                tooltip: l10n.markAllRead,
                onPressed: hasUnread
                    ? () => context.read<NotificationsCubit>().markAllRead()
                    : null,
                icon: const Icon(Icons.done_all),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (context, state) {
          return switch (state) {
            NotificationsLoading() => const AppLoading(),
            NotificationsError(:final message) => AppErrorView(
              message: message,
              onRetry: () => context.read<NotificationsCubit>().load(),
            ),
            NotificationsLoaded(:final items) =>
              items.isEmpty
                  ? RefreshIndicator(
                      onRefresh: () =>
                          context.read<NotificationsCubit>().refresh(),
                      child: ListView(
                        children: [
                          const SizedBox(height: 120),
                          AppEmptyView(
                            icon: Icons.notifications_none_outlined,
                            message: l10n.emptyNotifications,
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () =>
                          context.read<NotificationsCubit>().refresh(),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        itemCount: items.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) =>
                            _NotificationTile(notification: items[index]),
                      ),
                    ),
          };
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final theme = context.textTheme;
    final unread = !notification.isRead;
    return InkWell(
      borderRadius: AppRadius.borderLg,
      onTap: unread
          ? () => context.read<NotificationsCubit>().markRead(notification.id)
          : null,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: unread
              ? context.primaryTint
              : context.colors.surfaceContainerLowest,
          borderRadius: AppRadius.borderLg,
          border: Border.all(color: context.colors.outline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.notifications_outlined,
              color: unread
                  ? AppColors.primary
                  : context.colors.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ErrorMessages.plainWording(notification.title),
                    style: theme.titleSmall?.copyWith(
                      fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  if (notification.body.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      ErrorMessages.plainWording(notification.body),
                      style: theme.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (notification.createdAt != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _formatDate(notification.createdAt!),
                      style: theme.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (unread) ...[
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: AppSpacing.xs),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.check),
                tooltip: 'تعليم كمقروء',
                color: AppColors.primary,
                visualDensity: VisualDensity.compact,
                onPressed: () => context.read<NotificationsCubit>().markRead(
                  notification.id,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)} '
        '${two(value.hour)}:${two(value.minute)}';
  }
}
