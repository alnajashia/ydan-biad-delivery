import 'dart:convert';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/storage/cache_helper.dart';
import '../../domain/entities/delivery_task.dart';

/// On-device courier task state, persisted in SharedPreferences.
///
/// The backend has no task-state field and `GET /courier/tasks`
/// returns only current tasks (awaiting-pickup pickups +
/// at-destination-branch / out-for-delivery deliveries), so three
/// things live here:
///
/// * favorites — the courier's starred tasks;
/// * progress — tasks the courier started («قيد الإنجاز», including
///   a collected pickup still in his custody until the branch
///   confirms receipt) and tasks they completed («منجزة»);
/// * cached tasks — the last-seen copy of every task, so the
///   assigned-tasks tab can still list past tasks after they leave
///   the backend's current list. Cached copies come only from real
///   API responses, never from sample data.
class CourierTaskStore {
  CourierTaskStore(this._cache);

  final CacheHelper _cache;

  static const int maxCachedTasks = 100;

  Set<int> _favorites = {};
  Set<int> _inProgress = {};
  Set<int> _completed = {};
  List<DeliveryTask> _cached = [];
  List<BranchTransferTripTask> _cachedTrips = [];
  bool _loaded = false;

  /// Ids the backend's live list returned on the last merge; null
  /// until the first successful fetch this session. A custody task
  /// (`to_source_branch`) absent from it has been received by the
  /// branch, so its pickup leg is done.
  Set<int>? _liveIds;
  final Set<int> _togglingFavorite = {};

  Set<int> get favorites => Set.unmodifiable(_favorites);
  Set<int> get inProgressIds => Set.unmodifiable(_inProgress);
  Set<int> get completedIds => Set.unmodifiable(_completed);
  List<DeliveryTask> get cachedTasks => List.unmodifiable(_cached);
  List<BranchTransferTripTask> get cachedTransferTrips =>
      List.unmodifiable(_cachedTrips);

  bool isFavorite(int id) => _favorites.contains(id);
  bool isInProgress(int id) => _inProgress.contains(id);
  bool isCompleted(int id) => _completed.contains(id);

  /// The owner's three task states for a task, from its backend
  /// status plus the local progress recorded here.
  CourierTaskState stateOf(DeliveryTask task) => courierTaskStateFor(
    task.status,
    inProgress: isInProgress(task.id),
    completed: isCompleted(task.id),
    leftLiveList: _liveIds != null && !_liveIds!.contains(task.id),
  );

  /// Current tasks first: anything the backend still lists, plus
  /// cached tasks that left the list (past tasks), newest first.
  ///
  /// A live copy that is OLDER than the cached one never wins
  /// (item 35): a list fetch that started before verify-pickup
  /// can land after it, still saying «لم يوزن بعد / لم يحسب بعد»
  /// for a shipment the courier already weighed and the system
  /// already priced. The weighed copy is kept, filled with any
  /// field only the live copy carries.
  List<DeliveryTask> mergedWith(
    List<DeliveryTask> live, {
    bool liveIsComplete = true,
  }) {
    // Only a complete live list proves a custody task left it
    // (branch receipt); a first page of many proves nothing.
    _liveIds = liveIsComplete ? {for (final t in live) t.id} : null;
    final cachedById = {for (final t in _cached) t.id: t};
    final mergedLive = [
      for (final t in live)
        if (cachedById[t.id] != null && cachedById[t.id]!.isNewerThan(t))
          cachedById[t.id]!.withFallbackFrom(t)
        else
          t.withFallbackFrom(cachedById[t.id] ?? t),
    ];
    final liveIds = {for (final t in live) t.id};
    // A pre-start task («عند المرسل» pickup / «في فرع التسليم»
    // delivery) absent from a COMPLETE live list was deleted
    // (soft delete), cancelled or reassigned before the courier
    // took custody: it must leave his lists, counts and search,
    // never linger as «لم تُنجز» from the on-device cache — the
    // same rule transfer trips already follow. Custody
    // (`to_source_branch`), out-for-delivery, on-hold and
    // terminal tasks stay as history/state by absence.
    bool vanishedPreStart(DeliveryTask t) =>
        liveIsComplete &&
        !liveIds.contains(t.id) &&
        (t.status == ShipmentStatus.awaitingPickup ||
            t.status == ShipmentStatus.atDestinationBranch);
    if (_cached.any(vanishedPreStart)) {
      final dropped = _cached.where(vanishedPreStart).map((t) => t.id).toSet();
      _cached = _cached.where((t) => !dropped.contains(t.id)).toList();
      _favorites.removeAll(dropped);
      _inProgress.removeAll(dropped);
      _completed.removeAll(dropped);
    }
    final past = _cached.where((t) => !liveIds.contains(t.id));
    return [...mergedLive, ...past];
  }

  Future<void> load() async {
    if (_loaded) return;
    _favorites = _readIds(StorageKeys.courierFavorites);
    _inProgress = _readIds(StorageKeys.courierInProgress);
    _completed = _readIds(StorageKeys.courierCompleted);
    _cached = _readCachedTasks();
    _cachedTrips = _readCachedTrips();
    _loaded = true;
    // Heal state written by older versions: a collected pickup was
    // marked completed at pickup confirmation, but it is in the
    // courier's custody («قيد الإنجاز») until branch receipt.
    await _healCustody(_cached);
  }

  Future<void> toggleFavorite(int id) async {
    // A rapid double tap must not toggle twice (back to the start).
    if (!_togglingFavorite.add(id)) return;
    try {
      await load();
      if (!_favorites.add(id)) _favorites.remove(id);
      await _cache.setString(
        StorageKeys.courierFavorites,
        jsonEncode(_favorites.toList()),
      );
    } finally {
      _togglingFavorite.remove(id);
    }
  }

  Future<void> markInProgress(int id) async {
    await load();
    // Starting (or confirming custody of) a task means it is not
    // done, whatever an older version recorded.
    _completed.remove(id);
    _inProgress.add(id);
    await _persistProgress();
  }

  Future<void> _persistProgress() async {
    await _cache.setString(
      StorageKeys.courierInProgress,
      jsonEncode(_inProgress.toList()),
    );
    await _cache.setString(
      StorageKeys.courierCompleted,
      jsonEncode(_completed.toList()),
    );
  }

  /// A task in the courier's custody (`to_source_branch`) is in
  /// progress, never completed, until the branch confirms receipt.
  Future<void> _healCustody(List<DeliveryTask> tasks) async {
    var changed = false;
    for (final t in tasks) {
      if (t.status != ShipmentStatus.toSourceBranch) continue;
      if (_completed.remove(t.id)) changed = true;
      if (_inProgress.add(t.id)) changed = true;
    }
    if (changed) await _persistProgress();
  }

  Future<void> markCompleted(int id) async {
    await load();
    _inProgress.remove(id);
    _completed.add(id);
    await _persistProgress();
  }

  /// Merges freshly fetched tasks into the cache and persists the
  /// bounded list. Per id the NEWEST copy wins (see [DeliveryTask.isNewerThan]):
  /// a stale unweighed list copy landing after verify-pickup must
  /// not erase the recorded weight/price from the courier's own
  /// list (item 35); whichever copy wins is filled with the
  /// fields only the other one carries (sender, branches).
  Future<void> cacheTasks(List<DeliveryTask> tasks) async {
    await load();
    final byId = {for (final t in _cached) t.id: t};
    for (final t in tasks) {
      final existing = byId[t.id];
      byId[t.id] = existing == null
          ? t
          : existing.isNewerThan(t)
          ? existing.withFallbackFrom(t)
          : t.withFallbackFrom(existing);
    }
    final all = byId.values.toList()..sort((a, b) => b.id.compareTo(a.id));
    _cached = all.take(maxCachedTasks).toList();
    await _healCustody(_cached);
    await _cache.setString(
      StorageKeys.courierCachedTasks,
      jsonEncode([for (final t in _cached) t.toJson()]),
    );
  }

  /// Live transfer trips merged with the local history: active
  /// trips from the backend plus past trips kept on-device. A
  /// trip that was in the courier's custody (`in_progress`) and
  /// left a COMPLETE live list was confirmed by the destination
  /// keeper — it becomes «منجزة» history, never vanishes. A
  /// scheduled trip that left the list was cancelled/reassigned
  /// before handover, so it is dropped, not marked done. A
  /// stale live copy never overwrites a newer cached one.
  List<BranchTransferTripTask> mergedTransferTrips(
    List<BranchTransferTripTask> live, {
    bool liveIsComplete = true,
  }) {
    final cachedById = {for (final t in _cachedTrips) t.id: t};
    final mergedLive = [
      for (final t in live)
        if (cachedById[t.id] != null && cachedById[t.id]!.isNewerThan(t))
          cachedById[t.id]!
        else
          t,
    ];
    final liveIds = {for (final t in live) t.id};
    final past = <BranchTransferTripTask>[];
    for (final t in _cachedTrips) {
      if (liveIds.contains(t.id)) continue;
      if (t.isDone || t.isCancelled) {
        past.add(t);
      } else if (t.isOnHold) {
        // Held is never done by absence and never dropped: the
        // carrier still has to resume it.
        past.add(t);
      } else if (liveIsComplete && t.isInProgress) {
        past.add(t.asCompleted());
      } else if (!liveIsComplete) {
        // An incomplete page proves nothing about absence.
        past.add(t);
      }
      // Scheduled + absent from a complete list: dropped.
    }
    return [...mergedLive, ...past];
  }

  /// Persists the merged trip list (live + history), bounded like
  /// the task cache, newest first.
  Future<void> cacheTransferTrips(
    List<BranchTransferTripTask> live, {
    bool liveIsComplete = true,
  }) async {
    await load();
    final merged = mergedTransferTrips(live, liveIsComplete: liveIsComplete);
    merged.sort((a, b) => b.id.compareTo(a.id));
    _cachedTrips = merged.take(maxCachedTasks).toList();
    await _cache.setString(
      StorageKeys.courierCachedTransferTrips,
      jsonEncode([for (final t in _cachedTrips) t.toJson()]),
    );
  }

  /// Persists one updated transfer trip (hold/resume result) in
  /// place of its cached copy, leaving the rest of the history
  /// untouched.
  Future<void> cacheTransferTrip(BranchTransferTripTask trip) async {
    await load();
    final byId = {for (final t in _cachedTrips) t.id: t};
    byId[trip.id] = trip;
    final all = byId.values.toList()..sort((a, b) => b.id.compareTo(a.id));
    _cachedTrips = all.take(maxCachedTasks).toList();
    await _cache.setString(
      StorageKeys.courierCachedTransferTrips,
      jsonEncode([for (final t in _cachedTrips) t.toJson()]),
    );
  }

  Set<int> _readIds(String key) {
    final raw = _cache.getString(key);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return {for (final v in decoded) (v as num).toInt()};
      }
    } catch (_) {}
    return {};
  }

  List<BranchTransferTripTask> _readCachedTrips() {
    final raw = _cache.getString(StorageKeys.courierCachedTransferTrips);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .where((e) => e['deleted_at'] == null)
            .map(BranchTransferTripTask.fromJson)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  List<DeliveryTask> _readCachedTasks() {
    final raw = _cache.getString(StorageKeys.courierCachedTasks);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .where((e) => e['deleted_at'] == null)
            .map(DeliveryTask.fromJson)
            .toList();
      }
    } catch (_) {}
    return [];
  }
}
