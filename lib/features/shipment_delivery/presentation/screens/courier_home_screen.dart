import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../data/datasources/courier_task_store.dart';
import '../../domain/entities/delivery_task.dart';
import '../../domain/repositories/courier_repository.dart';
import '../widgets/delivery_chrome.dart';
import '../widgets/task_card.dart';
import '../widgets/transfer_trip_card.dart';
import 'delivery_task_details_screen.dart';
import 'favorites_screen.dart';
import 'transfer_trip_details_screen.dart';

/// The courier's home (برومبت الموصّل): task counts — total / done /
/// remaining — plus the latest task the branch manager assigned that
/// the courier is currently working on, and a favorites shortcut.
///
/// Counts come from the real API: `GET /courier/tasks` returns the
/// courier's current tasks (remaining); done tasks are the ones this
/// device recorded as completed — the backend list stops returning a
/// task once it is collected/delivered, so the completed count can
/// only come from the on-device record.
class CourierHomeScreen extends StatefulWidget {
  const CourierHomeScreen({
    super.key,
    this.repository,
    this.store,
    this.onShowAllTasks,
    this.onShowNotifications,
    this.unreadNotifications = 0,
  });

  /// Injectable for tests; defaults to the DI-registered repository.
  final CourierRepository? repository;

  /// Injectable for tests; defaults to the DI-registered store.
  final CourierTaskStore? store;

  /// Opens the assigned-tasks tab (wired by the shell).
  final VoidCallback? onShowAllTasks;

  /// Opens the notifications tab (the greeting bell, wired by
  /// the shell like the customer app's home bell).
  final VoidCallback? onShowNotifications;

  /// Unread count for the bell badge (0 hides it).
  final int unreadNotifications;

  @override
  State<CourierHomeScreen> createState() => _CourierHomeScreenState();
}

class _CourierHomeScreenState extends State<CourierHomeScreen> {
  late final CourierRepository _repository =
      widget.repository ?? sl<CourierRepository>();
  late final CourierTaskStore _store = widget.store ?? sl<CourierTaskStore>();

  bool _loading = true;
  bool _opening = false;
  String? _error;
  List<DeliveryTask> _live = [];
  List<DeliveryTask> _merged = [];
  List<BranchTransferTripTask> _transferTrips = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _store.load();
    final result = await _repository.tasks();
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.message;
      }),
      (page) async {
        // Cache first so the assigned-tasks tab keeps past tasks.
        await _store.cacheTasks(page.items);
        // The backend total counts tasks AND transfer trips.
        final liveIsComplete =
            page.total <= page.items.length + page.transferTrips.length;
        await _store.cacheTransferTrips(
          page.transferTrips,
          liveIsComplete: liveIsComplete,
        );
        if (!mounted) return;
        setState(() {
          // Offline cache page: past tasks ride along, so only
          // current-status tasks count as live/assigned now.
          _live = page.fromCache
              ? page.items.where((t) => isCurrentTaskStatus(t.status)).toList()
              : page.items;
          // Live trips plus local history (done trips that left
          // the backend list stay visible, never vanish).
          _transferTrips = _store.cachedTransferTrips;
          _merged = _store.mergedWith(
            page.items,
            liveIsComplete: liveIsComplete,
          );
          _loading = false;
        });
      },
    );
  }

  int get _remaining =>
      _live.length + _transferTrips.where((t) => t.isActive).length;
  int get _done =>
      _merged.where((t) => _store.stateOf(t) == CourierTaskState.done).length +
      _transferTrips.where((t) => t.isDone).length;
  int get _total => _remaining + _done;

  /// The task the courier is currently working on: an in-progress
  /// task first, otherwise the most recently assigned current task
  /// (the backend sorts the list newest-first).
  DeliveryTask? get _currentTask {
    for (final t in _live) {
      if (_store.stateOf(t) == CourierTaskState.inProgress) return t;
    }
    if (_live.isNotEmpty) return _live.first;
    for (final t in _merged) {
      if (_store.stateOf(t) == CourierTaskState.inProgress) return t;
    }
    return null;
  }

  Future<void> _openTask(DeliveryTask task) async {
    if (_opening) return;
    _opening = true;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DeliveryTaskDetailsScreen(
          task: task,
          repository: widget.repository,
          store: _store,
        ),
      ),
    );
    _opening = false;
    if (mounted) _load();
  }

  Future<void> _openFavorites() async {
    if (_opening) return;
    _opening = true;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            FavoritesScreen(repository: widget.repository, store: _store),
      ),
    );
    _opening = false;
    if (mounted) setState(() {});
  }

  /// «مرحباً» + first and last name only, no comma — the
  /// customer app's home greeting (Ahmed, 2026-12-30/31).
  String _greeting(String? fullName) {
    final parts = (fullName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'مرحباً';
    final name = parts.length == 1
        ? parts.first
        : '${parts.first} ${parts.last}';
    return 'مرحباً $name';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = _currentTask;
    final user = context.watch<AuthCubit?>()?.currentUser;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Greeting at the far right, notifications bell in
            // a circle at the far left — exactly the customer
            // app's home header. No other header icons.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _greeting(user?.fullName),
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.headlineMedium?.copyWith(
                        fontSize: 19,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: context.theme.dividerColor),
                        ),
                        child: IconButton(
                          icon: const Icon(
                            Icons.notifications_outlined,
                            size: 22,
                          ),
                          tooltip: l10n.navNotifications,
                          onPressed: widget.onShowNotifications,
                        ),
                      ),
                      if (widget.unreadNotifications > 0)
                        PositionedDirectional(
                          top: -2,
                          end: -2,
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 20,
                              minHeight: 20,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              widget.unreadNotifications > 9
                                  ? '9+'
                                  : '${widget.unreadNotifications}',
                              style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const AppLoading()
                  : _error != null
                  ? AppErrorView(message: _error!, onRetry: _load)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.sm,
                          AppSpacing.page,
                          AppSpacing.xxl,
                        ),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _CountCard(
                                  label: l10n.homeTotalTasks,
                                  value: _total,
                                  icon: Icons.assignment_outlined,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: _CountCard(
                                  label: l10n.homeDoneTasks,
                                  value: _done,
                                  icon: Icons.check_circle_outline,
                                  color: AppColors.secondary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: _CountCard(
                                  label: l10n.homeRemainingTasks,
                                  value: _remaining,
                                  icon: Icons.pending_actions_outlined,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          Text(
                            l10n.homeCurrentTask,
                            style: context.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          if (current != null)
                            TaskCard(
                              task: current,
                              store: _store,
                              onTap: () => _openTask(current),
                              onFavoriteChanged: () => setState(() {}),
                            )
                          else
                            DeliveryCard(
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.inbox_outlined,
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(child: Text(l10n.homeNoCurrentTask)),
                                ],
                              ),
                            ),
                          for (final trip in _transferTrips.where(
                            (t) => t.isActive,
                          )) ...[
                            const SizedBox(height: AppSpacing.md),
                            TransferTripCard(
                              trip: trip,
                              onTap: () async {
                                if (_opening) return;
                                _opening = true;
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => TransferTripDetailsScreen(
                                      trip: trip,
                                      repository: widget.repository,
                                      store: _store,
                                    ),
                                  ),
                                );
                                _opening = false;
                                if (mounted) _load();
                              },
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          InkWell(
                            borderRadius: AppRadius.borderLg,
                            onTap: _openFavorites,
                            child: DeliveryCard(
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Text(
                                      l10n.favoritesTitle,
                                      style: context.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    '${_store.favorites.length}',
                                    style: context.textTheme.titleSmall
                                        ?.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward_ios,
                                    size: 16,
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (widget.onShowAllTasks != null) ...[
                            const SizedBox(height: AppSpacing.lg),
                            TextButton(
                              onPressed: widget.onShowAllTasks,
                              child: Text(l10n.assignedTasksTitle),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          InkWell(
                            borderRadius: AppRadius.borderLg,
                            onTap: () => context.read<AuthCubit?>()?.logout(),
                            child: DeliveryCard(
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.logout,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Text(
                                      l10n.logoutButton,
                                      style: context.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = context.textTheme;
    return DeliveryCard(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.lg,
        horizontal: AppSpacing.sm,
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '$value',
            style: theme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
