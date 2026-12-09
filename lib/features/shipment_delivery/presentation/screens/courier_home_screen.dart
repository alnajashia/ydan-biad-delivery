import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_states.dart';
import '../../domain/entities/delivery_task.dart';
import '../cubit/courier_tasks_cubit.dart';
import '../widgets/delivery_chrome.dart';
import 'delivery_task_details_screen.dart';

/// The courier's home: my tasks in two tabs — pickups from senders
/// and deliveries to recipients — fed live by GET /courier/tasks.
class CourierHomeScreen extends StatelessWidget {
  const CourierHomeScreen({super.key, this.cubit});

  /// Injectable for tests; defaults to the DI-registered cubit.
  final CourierTasksCubit? cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => cubit ?? sl<CourierTasksCubit>()..load(),
      child: const _CourierHomeView(),
    );
  }
}

class _CourierHomeView extends StatelessWidget {
  const _CourierHomeView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tasksTitle),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: BlocBuilder<CourierTasksCubit, CourierTasksState>(
              builder: (context, state) {
                final counts = state is CourierTasksLoaded
                    ? state.counts
                    : const <String, int>{};
                return SegmentedButton<CourierTaskKind>(
                  segments: [
                    ButtonSegment(
                      value: CourierTaskKind.pickup,
                      icon: const Icon(Icons.call_received_outlined),
                      label: Text(
                        '${l10n.pickupTab} (${counts['pickup'] ?? 0})',
                      ),
                    ),
                    ButtonSegment(
                      value: CourierTaskKind.delivery,
                      icon: const Icon(Icons.call_made_outlined),
                      label: Text(
                        '${l10n.deliveryTab} (${counts['delivery'] ?? 0})',
                      ),
                    ),
                  ],
                  selected: {state.kind},
                  onSelectionChanged: (selection) => context
                      .read<CourierTasksCubit>()
                      .selectKind(selection.first),
                );
              },
            ),
          ),
          const Expanded(child: _TaskList()),
        ],
      ),
    );
  }
}

class _TaskList extends StatelessWidget {
  const _TaskList();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<CourierTasksCubit, CourierTasksState>(
      builder: (context, state) {
        return switch (state) {
          CourierTasksLoading() => const AppLoading(),
          CourierTasksError(:final message) => AppErrorView(
            message: message,
            onRetry: () => context.read<CourierTasksCubit>().refresh(),
          ),
          CourierTasksLoaded(:final items, :final kind) =>
            items.isEmpty
                ? RefreshIndicator(
                    onRefresh: () =>
                        context.read<CourierTasksCubit>().refresh(),
                    child: ListView(
                      children: [
                        const SizedBox(height: 120),
                        AppEmptyView(
                          icon: kind == CourierTaskKind.pickup
                              ? Icons.call_received_outlined
                              : Icons.call_made_outlined,
                          message: kind == CourierTaskKind.pickup
                              ? l10n.emptyPickupTasks
                              : l10n.emptyDeliveryTasks,
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () =>
                        context.read<CourierTasksCubit>().refresh(),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) =>
                          _TaskCard(task: items[index]),
                    ),
                  ),
        };
      },
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task});

  final DeliveryTask task;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.textTheme;
    return InkWell(
      borderRadius: AppRadius.borderLg,
      onTap: () async {
        final changed = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => DeliveryTaskDetailsScreen(task: task),
          ),
        );
        if (changed == true && context.mounted) {
          context.read<CourierTasksCubit>().refresh();
        }
      },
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight,
                    borderRadius: AppRadius.borderMd,
                  ),
                  child: Text(
                    task.statusLabel(l10n),
                    style: theme.labelMedium?.copyWith(
                      color: AppColors.secondaryTextOnLight,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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
                Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(l10n.parcelsCount(task.parcelCount)),
                const SizedBox(width: AppSpacing.lg),
                Icon(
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
