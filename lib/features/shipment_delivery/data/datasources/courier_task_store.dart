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
/// * progress — tasks the courier started («قيد الإنجاز») and tasks
///   they completed («منجزة», by a successful verification);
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
  bool _loaded = false;
  final Set<int> _togglingFavorite = {};

  Set<int> get favorites => Set.unmodifiable(_favorites);
  Set<int> get inProgressIds => Set.unmodifiable(_inProgress);
  Set<int> get completedIds => Set.unmodifiable(_completed);
  List<DeliveryTask> get cachedTasks => List.unmodifiable(_cached);

  bool isFavorite(int id) => _favorites.contains(id);
  bool isInProgress(int id) => _inProgress.contains(id);
  bool isCompleted(int id) => _completed.contains(id);

  /// The owner's three task states for a task, from its backend
  /// status plus the local progress recorded here.
  CourierTaskState stateOf(DeliveryTask task) => courierTaskStateFor(
    task.status,
    inProgress: isInProgress(task.id),
    completed: isCompleted(task.id),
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
  List<DeliveryTask> mergedWith(List<DeliveryTask> live) {
    final cachedById = {for (final t in _cached) t.id: t};
    final mergedLive = [
      for (final t in live)
        if (cachedById[t.id] != null && _isNewer(cachedById[t.id]!, t))
          cachedById[t.id]!.withFallbackFrom(t)
        else
          t,
    ];
    final liveIds = {for (final t in live) t.id};
    final past = _cached.where((t) => !liveIds.contains(t.id));
    return [...mergedLive, ...past];
  }

  /// Whether [a] is a later state of the same shipment than [b]:
  /// a further-along status, or a recorded weight/price where the
  /// other copy still has none.
  static bool _isNewer(DeliveryTask a, DeliveryTask b) {
    final rankA = _statusRank(a.status);
    final rankB = _statusRank(b.status);
    if (rankA != rankB) return rankA > rankB;
    if (a.totalWeightKg != null && b.totalWeightKg == null) return true;
    if (a.totalPriceRial != null && b.totalPriceRial == null) return true;
    return false;
  }

  static int _statusRank(ShipmentStatus status) => switch (status) {
    ShipmentStatus.awaitingPickup => 0,
    ShipmentStatus.toSourceBranch => 1,
    ShipmentStatus.atSourceBranch => 2,
    ShipmentStatus.inTransit => 3,
    ShipmentStatus.atDestinationBranch => 4,
    ShipmentStatus.outForDelivery => 5,
    ShipmentStatus.delivered => 6,
    ShipmentStatus.onHold => -1,
    ShipmentStatus.cancelled => -1,
  };

  Future<void> load() async {
    if (_loaded) return;
    _favorites = _readIds(StorageKeys.courierFavorites);
    _inProgress = _readIds(StorageKeys.courierInProgress);
    _completed = _readIds(StorageKeys.courierCompleted);
    _cached = _readCachedTasks();
    _loaded = true;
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
    if (_completed.contains(id)) return;
    _inProgress.add(id);
    await _cache.setString(
      StorageKeys.courierInProgress,
      jsonEncode(_inProgress.toList()),
    );
  }

  Future<void> markCompleted(int id) async {
    await load();
    _inProgress.remove(id);
    _completed.add(id);
    await _cache.setString(
      StorageKeys.courierInProgress,
      jsonEncode(_inProgress.toList()),
    );
    await _cache.setString(
      StorageKeys.courierCompleted,
      jsonEncode(_completed.toList()),
    );
  }

  /// Merges freshly fetched tasks into the cache and persists the
  /// bounded list. Per id the NEWEST copy wins (see [_isNewer]):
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
          : _isNewer(existing, t)
          ? existing.withFallbackFrom(t)
          : t.withFallbackFrom(existing);
    }
    final all = byId.values.toList()
      ..sort((a, b) => b.id.compareTo(a.id));
    _cached = all.take(maxCachedTasks).toList();
    await _cache.setString(
      StorageKeys.courierCachedTasks,
      jsonEncode([for (final t in _cached) t.toJson()]),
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

  List<DeliveryTask> _readCachedTasks() {
    final raw = _cache.getString(StorageKeys.courierCachedTasks);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(
              (e) =>
                  DeliveryTask.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
    } catch (_) {}
    return [];
  }
}
