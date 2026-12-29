import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/delivery_task.dart';
import '../../domain/entities/shipment_price_breakdown.dart';
import '../../domain/repositories/courier_repository.dart';
import '../datasources/courier_remote_data_source.dart';
import '../datasources/courier_task_store.dart';

/// Courier repository with the offline contract (Ahmed,
/// 2026-12-29):
///
/// * Reads (task list, task/shipment details) serve the on-device
///   cache when the network is gone — the courier keeps seeing
///   his tasks/shipments/details offline. A successful read
///   refreshes that cache first.
/// * Mutations (price preview, verify pickup/delivery, start
///   delivery, hold/resume) are online-only: offline they fail
///   with «غير متصل بالإنترنت» and nothing is recorded locally
///   as if it had happened.
class CourierRepositoryImpl implements CourierRepository {
  const CourierRepositoryImpl(this._remote, {CourierTaskStore? store})
    : _store = store;

  final CourierRemoteDataSource _remote;
  final CourierTaskStore? _store;

  @override
  Future<Result<CourierTaskPage>> tasks({
    CourierTaskKind? kind,
    ShipmentStatus? status,
    int page = 1,
  }) async {
    try {
      final result = await _remote.tasks(
        kind: kind,
        status: status,
        page: page,
      );
      final store = _store;
      if (store != null && kind == null && status == null) {
        // Keep the offline copy in step with every live list.
        await store.cacheTasks(result.items);
        await store.cacheTransferTrips(
          result.transferTrips,
          liveIsComplete:
              result.total <= result.items.length + result.transferTrips.length,
        );
      }
      return Success(result);
    } catch (e) {
      if (_isOffline(e)) {
        final cached = await _cachedPage(kind: kind, status: status);
        if (cached != null) return Success(cached);
      }
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<DeliveryTask>> task(int id) async {
    try {
      final result = await _remote.task(id);
      await _store?.cacheTasks([result]);
      return Success(result);
    } catch (e) {
      if (_isOffline(e)) {
        final store = _store;
        if (store != null) {
          await store.load();
          for (final cached in store.cachedTasks) {
            if (cached.id == id) return Success(cached);
          }
        }
      }
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  /// The cached task/shipment list as a page, or null when the
  /// device has never seen a task (then «غير متصل بالإنترنت» is
  /// the honest answer).
  Future<CourierTaskPage?> _cachedPage({
    CourierTaskKind? kind,
    ShipmentStatus? status,
  }) async {
    final store = _store;
    if (store == null) return null;
    await store.load();
    var items = store.cachedTasks;
    if (kind != null) items = items.where((t) => t.kind == kind).toList();
    if (status != null) {
      items = items.where((t) => t.status == status).toList();
    }
    final trips = kind == null || kind == CourierTaskKind.branchTransferTrip
        ? store.cachedTransferTrips
        : const <BranchTransferTripTask>[];
    if (items.isEmpty && trips.isEmpty) return null;
    return CourierTaskPage(
      items: items,
      transferTrips: trips,
      counts: {
        'all': items.length + trips.length,
        'pickup': items.where((t) => t.kind == CourierTaskKind.pickup).length,
        'delivery': items
            .where((t) => t.kind == CourierTaskKind.delivery)
            .length,
      },
      currentPage: 1,
      lastPage: 1,
      total: items.length + trips.length,
      fromCache: true,
    );
  }

  bool _isOffline(Object e) =>
      e is NoInternetException || e is RequestTimeoutException;

  // --- Mutations: online-only, never cached or faked offline. ---

  @override
  Future<Result<ShipmentPriceBreakdown>> pricePreview(
    DeliveryTask task,
    double actualWeightKg, {
    List<ParcelWeightEntry>? parcelWeights,
  }) => _guard(
    () => _remote.pricePreview(
      task,
      actualWeightKg,
      parcelWeights: parcelWeights,
    ),
  );

  @override
  Future<Result<PickupVerificationResult>> verifyPickup(
    int id,
    String code, {
    double? actualWeightKg,
    List<ParcelWeightEntry>? parcelWeights,
  }) => _guard(
    () => _remote.verifyPickup(
      id,
      code,
      actualWeightKg: actualWeightKg,
      parcelWeights: parcelWeights,
    ),
  );

  @override
  Future<Result<DeliveryTask>> startDelivery(int id) =>
      _guard(() => _remote.startDelivery(id));

  @override
  Future<Result<DeliveryTask>> verifyDelivery(int id, String code) =>
      _guard(() => _remote.verifyDelivery(id, code));

  @override
  Future<Result<DeliveryTask>> holdTask(int id, {String? reason}) =>
      _guard(() => _remote.holdTask(id, reason: reason));

  @override
  Future<Result<DeliveryTask>> resumeTask(int id) =>
      _guard(() => _remote.resumeTask(id));

  @override
  Future<Result<BranchTransferTripTask>> holdTransferTrip(
    int id, {
    String? reason,
  }) => _guard(() => _remote.holdTransferTrip(id, reason: reason));

  @override
  Future<Result<BranchTransferTripTask>> resumeTransferTrip(int id) =>
      _guard(() => _remote.resumeTransferTrip(id));

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }
}
