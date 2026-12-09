import 'package:flutter/material.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/datasources/courier_task_store.dart';
import '../../domain/entities/delivery_task.dart';
import 'delivery_chrome.dart';

/// One task row, shared by the home screen, the assigned-tasks tab
/// and the favorites list: shipment number + the owner's task state
/// (غير منجزة / قيد الإنجاز / منجزة), party name, route, parcels /
/// weight / price, and the per-task favorite star (persisted in
/// [CourierTaskStore]).
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.store,
    required this.onTap,
    required this.onFavoriteChanged,
  });

  final DeliveryTask task;
  final CourierTaskStore store;
  final VoidCallback onTap;
  final VoidCallback onFavoriteChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.textTheme;
    final state = store.stateOf(task);
    final favorite = store.isFavorite(task.id);
    return InkWell(
      borderRadius: AppRadius.borderLg,
      onTap: onTap,
      child: DeliveryCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '#${task.id}',
                    style: theme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _StateBadge(state: state),
                IconButton(
                  key: ValueKey('favorite-${task.id}'),
                  icon: Icon(
                    favorite ? Icons.star : Icons.star_border,
                    color: favorite
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  tooltip: l10n.favoritesTitle,
                  onPressed: () async {
                    await store.toggleFavorite(task.id);
                    onFavoriteChanged();
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              task.isPickup
                  ? (task.pickupPerson ?? task.recipientName)
                  : task.recipientName,
              style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (task.routeLabel.isNotEmpty)
              Text(
                task.routeLabel,
                style: theme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            const Divider(height: AppSpacing.lg),
            Row(
              children: [
                const Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(l10n.parcelsCount(task.parcelCount)),
                const SizedBox(width: AppSpacing.lg),
                const Icon(
                  Icons.scale_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(l10n.kgValue(task.totalWeightKg.toStringAsFixed(2))),
                const Spacer(),
                Text(
                  l10n.rialValue(formatRial(task.totalPriceRial)),
                  style: theme.titleSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StateBadge extends StatelessWidget {
  const _StateBadge({required this.state});

  final CourierTaskState state;

  @override
  Widget build(BuildContext context) {
    final theme = context.textTheme;
    final (Color background, Color foreground) = switch (state) {
      CourierTaskState.done => (
        AppColors.secondaryLight,
        AppColors.secondaryTextOnLight,
      ),
      CourierTaskState.inProgress => (
        AppColors.primaryLight,
        AppColors.primary,
      ),
      CourierTaskState.notDone => (
        AppColors.surfaceMuted,
        AppColors.textSecondary,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.borderMd,
      ),
      child: Text(
        state.label,
        style: theme.labelMedium?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
