import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_lottie.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/app_states.dart';
import '../../data/datasources/courier_task_store.dart';
import '../../domain/entities/delivery_task.dart';
import '../../domain/repositories/courier_repository.dart';
import '../widgets/task_card.dart';
import '../widgets/transfer_trip_card.dart';
import 'delivery_task_details_screen.dart';
import 'transfer_trip_details_screen.dart';

/// The filter set of the assigned-tasks tab — the same shape as the
/// customer app's shipment-history filters (an «all» tab plus one tab
/// per state, each with its count), with «المهام الحالية» first and
/// clearly reachable.
enum AssignedTasksFilter { all, current, notDone, inProgress, onHold, done }

/// «المهام المسندة» — every task assigned to the courier, current
/// and past, with the customer-app style filter tabs.
///
/// The backend's `GET /courier/tasks` returns only current tasks, so
/// past tasks come from the on-device cache of tasks the courier has
/// already seen ([CourierTaskStore.mergedWith]); both halves are real
/// API data, never sample data.
class AssignedTasksScreen extends StatefulWidget {
  const AssignedTasksScreen({super.key, this.repository, this.store});

  /// Injectable for tests; defaults to the DI-registered repository.
  final CourierRepository? repository;

  /// Injectable for tests; defaults to the DI-registered store.
  final CourierTaskStore? store;

  @override
  State<AssignedTasksScreen> createState() => _AssignedTasksScreenState();
}

class _AssignedTasksScreenState extends State<AssignedTasksScreen> {
  late final CourierRepository _repository =
      widget.repository ?? sl<CourierRepository>();
  late final CourierTaskStore _store = widget.store ?? sl<CourierTaskStore>();

  AssignedTasksFilter _filter = AssignedTasksFilter.current;
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesTask(DeliveryTask t) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      t.trackingNumber,
      t.recipientName,
      t.recipientPhone,
      t.senderName ?? '',
      t.senderPhone ?? '',
      t.pickupPerson ?? '',
      t.senderBranchName ?? '',
      t.receiverBranchName ?? '',
      t.addressCity,
      t.addressDetails,
    ].any((v) => v.toLowerCase().contains(q));
  }

  bool _matchesTrip(BranchTransferTripTask t) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      t.tripNumber,
      t.sourceBranchName,
      t.destinationBranchName,
      for (final s in t.shipments) s.trackingNumber,
      for (final s in t.shipments) s.recipientName ?? '',
    ].any((v) => v.toLowerCase().contains(q));
  }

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

  List<DeliveryTask> get _filtered {
    final liveIds = {for (final t in _live) t.id};
    final byFilter = switch (_filter) {
      AssignedTasksFilter.all => _merged,
      AssignedTasksFilter.current =>
        _merged
            .where(
              (t) =>
                  (liveIds.contains(t.id) && isCurrentTaskStatus(t.status)) ||
                  _store.stateOf(t) == CourierTaskState.inProgress ||
                  _store.stateOf(t) == CourierTaskState.onHold,
            )
            .toList(),
      AssignedTasksFilter.notDone =>
        _merged
            .where((t) => _store.stateOf(t) == CourierTaskState.notDone)
            .toList(),
      AssignedTasksFilter.inProgress =>
        _merged
            .where((t) => _store.stateOf(t) == CourierTaskState.inProgress)
            .toList(),
      AssignedTasksFilter.onHold =>
        _merged
            .where((t) => _store.stateOf(t) == CourierTaskState.onHold)
            .toList(),
      AssignedTasksFilter.done =>
        _merged
            .where((t) => _store.stateOf(t) == CourierTaskState.done)
            .toList(),
    };
    return byFilter.where(_matchesTask).toList();
  }

  List<BranchTransferTripTask> get _filteredTrips =>
      _tripsByFilter.where(_matchesTrip).toList();

  List<BranchTransferTripTask> get _tripsByFilter => switch (_filter) {
    AssignedTasksFilter.all => _transferTrips,
    AssignedTasksFilter.current =>
      _transferTrips.where((t) => t.isActive).toList(),
    AssignedTasksFilter.notDone =>
      _transferTrips.where((t) => t.isScheduled).toList(),
    AssignedTasksFilter.inProgress =>
      _transferTrips.where((t) => t.isInProgress).toList(),
    AssignedTasksFilter.onHold =>
      _transferTrips.where((t) => t.isOnHold).toList(),
    // Done trips come from the local history (they leave the
    // backend list once the destination keeper confirms).
    AssignedTasksFilter.done => _transferTrips.where((t) => t.isDone).toList(),
  };

  int _tripCount(AssignedTasksFilter filter) {
    final saved = _filter;
    _filter = filter;
    final count = _filteredTrips.length;
    _filter = saved;
    return count;
  }

  int _count(AssignedTasksFilter filter) {
    final saved = _filter;
    _filter = filter;
    final count = _filtered.length + _tripCount(filter);
    _filter = saved;
    return count;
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

  Future<void> _openTrip(BranchTransferTripTask trip) async {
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
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = _filtered;
    final trips = _filteredTrips;
    return Scaffold(
      appBar: AppScreenHeader(
        title: l10n.assignedTasksTitle,
        showBack: false,
        decorativeIcon: Icons.assignment_outlined,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'ابحث برقم الشحنة أو الاسم أو الهاتف أو الفرع',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'مسح البحث',
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                for (final filter in AssignedTasksFilter.values)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: AppSpacing.sm,
                    ),
                    child: _FilterChip(
                      label: switch (filter) {
                        AssignedTasksFilter.all =>
                          '${l10n.filterAll} (${_count(filter)})',
                        AssignedTasksFilter.current =>
                          '${l10n.filterCurrent} (${_count(filter)})',
                        AssignedTasksFilter.notDone =>
                          '${l10n.filterNotDone} (${_count(filter)})',
                        AssignedTasksFilter.inProgress =>
                          '${l10n.filterInProgress} (${_count(filter)})',
                        AssignedTasksFilter.onHold =>
                          '${l10n.filterOnHold} (${_count(filter)})',
                        AssignedTasksFilter.done =>
                          '${l10n.filterDone} (${_count(filter)})',
                      },
                      selected: _filter == filter,
                      onTap: () => setState(() => _filter = filter),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const AppLoading()
                : _error != null
                ? AppErrorView(message: _error!, onRetry: _load)
                : items.isEmpty && trips.isEmpty
                ? RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      children: [
                        const SizedBox(height: 120),
                        AppEmptyView(
                          lottieAsset: AppLottieAssets.onboardingDelivery,
                          message: _query.trim().isEmpty
                              ? l10n.emptyAssignedTasks
                              : 'لا توجد نتائج مطابقة لبحثك',
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: trips.length + items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) => index < trips.length
                          ? TransferTripCard(
                              trip: trips[index],
                              onTap: () => _openTrip(trips[index]),
                            )
                          : TaskCard(
                              task: items[index - trips.length],
                              store: _store,
                              onTap: () =>
                                  _openTask(items[index - trips.length]),
                              onFavoriteChanged: () => setState(() {}),
                            ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.textTheme;
    return InkWell(
      borderRadius: AppRadius.borderPill,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : context.colors.surfaceContainerLow,
          borderRadius: AppRadius.borderPill,
          border: Border.all(
            color: selected ? AppColors.primary : context.colors.outline,
          ),
        ),
        child: Text(
          label,
          style: theme.labelLarge?.copyWith(
            color: selected ? AppColors.white : context.colors.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
