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
  List<DeliveryTask> mergedWith(List<DeliveryTask> live) {
    final liveIds = {for (final t in live) t.id};
    final past = _cached.where((t) => !liveIds.contains(t.id));
    return [...live, ...past];
  }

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

  /// Merges freshly fetched tasks into the cache (newest copy wins
  /// per id) and persists the bounded list.
  Future<void> cacheTasks(List<DeliveryTask> tasks) async {
    await load();
    final byId = {for (final t in _cached) t.id: t};
    for (final t in tasks) {
      byId[t.id] = t;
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
