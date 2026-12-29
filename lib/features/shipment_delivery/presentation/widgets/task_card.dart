import 'package:flutter/material.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/reference/reference_data.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/datasources/courier_task_store.dart';
import '../../domain/entities/delivery_task.dart';
import 'delivery_chrome.dart';

/// One task row, shared by the home screen, the assigned-tasks tab
/// and the favorites list: shipment number + the owner's task state
/// (لم تُنجز / قيد الإنجاز / معلقة / منجزة), party name, route, parcels /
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
                    task.displayShipmentNumber,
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
                        : context.colors.onSurfaceVariant,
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
              // Pickup: the sender side (person present, else the
              // sender) — never the recipient. Delivery: recipient.
              task.contactName,
              style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              task.routeLabelFor(l10n),
              style: theme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const Divider(height: AppSpacing.lg),
            Row(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: context.colors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(task.parcelCountLabelFor(l10n)),
                const SizedBox(width: AppSpacing.lg),
                Icon(
                  Icons.scale_outlined,
                  size: 18,
                  color: context.colors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(task.totalWeightLabelFor(l10n)),
                const Spacer(),
                Text(
                  task.totalPriceLabelFor(l10n),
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
      CourierTaskState.done => (context.secondaryTint, context.onSecondaryTint),
      CourierTaskState.inProgress => (context.primaryTint, AppColors.primary),
      CourierTaskState.onHold => (context.primaryTint, AppColors.primary),
      CourierTaskState.notDone => (
        context.colors.surfaceContainerLow,
        context.colors.onSurfaceVariant,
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
        ReferenceLabels.taskState(state),
        style: theme.labelMedium?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
