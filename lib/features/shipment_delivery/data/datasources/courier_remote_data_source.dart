import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/error_model.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/number_parsing.dart';
import '../../domain/entities/delivery_task.dart';
import '../../domain/entities/shipment_price_breakdown.dart';

/// Talks to the courier endpoints (`/courier/tasks…`) through the
/// core [ApiClient]. The backend only ever returns the signed-in
/// courier's own tasks — anything else answers 404.
class CourierRemoteDataSource {
  const CourierRemoteDataSource(this._client);
  final ApiClient _client;

  /// GET /courier/tasks — ALL pages of my tasks plus the
  /// per-kind counters (`counts: {all, pickup, delivery}`).
  /// The backend paginates (15 by default); fetching one page
  /// silently hid tasks/trips beyond it and understated the
  /// home counts, so every page is merged here.
  Future<CourierTaskPage> tasks({
    CourierTaskKind? kind,
    ShipmentStatus? status,
    int page = 1,
  }) async {
    final first = await _tasksPage(kind: kind, status: status, page: page);
    if (!first.hasMore) return first;
    final items = [...first.items];
    final trips = [...first.transferTrips];
    var current = first;
    while (current.hasMore) {
      current = await _tasksPage(
        kind: kind,
        status: status,
        page: current.currentPage + 1,
      );
      items.addAll(current.items);
      trips.addAll(current.transferTrips);
    }
    return CourierTaskPage(
      items: items,
      transferTrips: trips,
      counts: first.counts,
      currentPage: current.currentPage,
      lastPage: current.lastPage,
      total: first.total,
    );
  }

  Future<CourierTaskPage> _tasksPage({
    CourierTaskKind? kind,
    ShipmentStatus? status,
    int page = 1,
  }) async {
    final response = await _client.get(
      ApiEndpoints.courierTasks,
      queryParameters: {
        'page': page,
        'per_page': 100,
        if (kind != null) 'kind': kind.value,
        if (status != null) 'status': status.value,
      },
    );
    final map = _asMap(response);
    final rawItems = map['data'];
    final rawMaps = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
        : const <Map<String, dynamic>>[];
    // Transfer trips ride in `data` with kind=branch_transfer_trip;
    // they are trips, not shipments — never parse them as tasks.
    bool isTransfer(Map<String, dynamic> e) =>
        e['kind'] == 'branch_transfer_trip' ||
        e['task_kind'] == 'branch_transfer_trip';
    // Shipments/trips are soft-deleted on the server: a row
    // carrying `deleted_at` never enters the courier's lists,
    // counts or search, even if a payload still carries it.
    final items = rawMaps
        .where((e) => !isTransfer(e) && e['deleted_at'] == null)
        .map(DeliveryTask.fromJson)
        .toList();
    final transferTrips = rawMaps
        .where((e) => isTransfer(e) && e['deleted_at'] == null)
        .map(BranchTransferTripTask.fromJson)
        .toList();
    final rawCounts = map['counts'];
    final counts = rawCounts is Map
        ? rawCounts.map(
            (k, v) => MapEntry(k.toString(), parseBackendInt(v) ?? 0),
          )
        : const <String, int>{};
    final meta = map['meta'] is Map
        ? Map<String, dynamic>.from(map['meta'] as Map)
        : const <String, dynamic>{};
    return CourierTaskPage(
      items: items,
      transferTrips: transferTrips,
      counts: counts,
      currentPage: parseBackendInt(meta['current_page']) ?? page,
      lastPage: parseBackendInt(meta['last_page']) ?? page,
      // The backend total counts shipment tasks AND transfer
      // trips; the fallback must too, or «is this the complete
      // live list?» is answered wrong whenever a trip rides along.
      total:
          parseBackendInt(meta['total']) ?? items.length + transferTrips.length,
    );
  }

  /// GET /courier/tasks/{id} → `{shipment, task_kind}` with parcels,
  /// schedule and branches loaded.
  Future<DeliveryTask> task(int id) async {
    final response = await _client.get(ApiEndpoints.courierTask(id));
    final map = _asMap(response);
    return DeliveryTask.fromJson(
      _shipmentJson(map),
      kindOverride: CourierTaskKind.fromValue(map['task_kind']),
    );
  }

  /// POST /courier/tasks/{id}/price-preview — prices the weighed
  /// actual weight (shipping charge + pickup delivery fee = total)
  /// without recording it; the sender sees the real system price
  /// before giving the pickup code.
  Future<ShipmentPriceBreakdown> pricePreview(
    DeliveryTask task,
    double actualWeightKg, {
    List<ParcelWeightEntry>? parcelWeights,
  }) async {
    final response = await _client.post(
      ApiEndpoints.courierPricePreview(task.id),
      data: {
        'actual_weight': actualWeightKg,
        // Per-parcel weights ride along so the preview prices
        // exactly what verify-pickup will record per parcel.
        if (parcelWeights != null && parcelWeights.isNotEmpty)
          'parcel_weights': [for (final e in parcelWeights) e.toJson()],
      },
    );
    final map = _asMap(response);
    final price = map['price'];
    final breakdown = price is Map
        ? priceBreakdownFromPreview(
            task,
            actualWeightKg,
            Map<String, dynamic>.from(price),
          )
        : null;
    if (breakdown == null) {
      throw ServerException(
        const ErrorModel(statusCode: 0, message: 'تعذر حساب السعر الآن'),
      );
    }
    return breakdown;
  }

  /// POST /courier/tasks/{id}/verify-pickup — verifies the sender's
  /// pickup code and sends the total actual weight the courier
  /// weighed (`actual_weight`, kg) so the backend records it and
  /// calculates the price from it; the response carries the updated
  /// shipment (real weight/price, sender branch still null until
  /// branch receipt) plus the branch handover code.
  Future<PickupVerificationResult> verifyPickup(
    int id,
    String code, {
    double? actualWeightKg,
    List<ParcelWeightEntry>? parcelWeights,
  }) async {
    final response = await _client.post(
      ApiEndpoints.courierVerifyPickup(id),
      data: {
        'code': code,
        'actual_weight': ?actualWeightKg,
        // The backend records each parcel's real weight (and the
        // shipment total as their sum) — the courier weighed
        // parcels, not just a total.
        if (parcelWeights != null && parcelWeights.isNotEmpty)
          'parcel_weights': [for (final e in parcelWeights) e.toJson()],
      },
    );
    final map = _asMap(response);
    return PickupVerificationResult(
      task: DeliveryTask.fromJson(_shipmentJson(map)),
      branchConfirmationCode: map['branch_confirmation_code']?.toString() ?? '',
    );
  }

  /// POST /courier/tasks/{id}/start-delivery → out_for_delivery.
  Future<DeliveryTask> startDelivery(int id) async {
    final response = await _client.post(ApiEndpoints.courierStartDelivery(id));
    return DeliveryTask.fromJson(_shipmentJson(_asMap(response)));
  }

  /// POST /courier/tasks/{id}/hold with an optional
  /// `hold_reason` → `{"shipment": {...}}` in status `on_hold`
  /// («معلقة»), carrying `previous_status`, `held_at`,
  /// `hold_reason`.
  Future<DeliveryTask> holdTask(int id, {String? reason}) async {
    final trimmed = reason?.trim();
    final response = await _client.post(
      ApiEndpoints.courierHold(id),
      data: {if (trimmed != null && trimmed.isNotEmpty) 'hold_reason': trimmed},
    );
    return DeliveryTask.fromJson(_shipmentJson(_asMap(response)));
  }

  /// POST /courier/tasks/{id}/resume → the task back in its
  /// `previous_status`, hold record cleared.
  Future<DeliveryTask> resumeTask(int id) async {
    final response = await _client.post(ApiEndpoints.courierResume(id));
    return DeliveryTask.fromJson(_shipmentJson(_asMap(response)));
  }

  /// POST /courier/transfer-trips/{id}/hold with an optional
  /// `hold_reason` → `{"transfer_trip": {...}}` «معلقة».
  Future<BranchTransferTripTask> holdTransferTrip(
    int id, {
    String? reason,
  }) async {
    final trimmed = reason?.trim();
    final response = await _client.post(
      ApiEndpoints.courierTransferTripHold(id),
      data: {if (trimmed != null && trimmed.isNotEmpty) 'hold_reason': trimmed},
    );
    return BranchTransferTripTask.fromJson(_transferTripJson(_asMap(response)));
  }

  /// POST /courier/transfer-trips/{id}/resume → the trip back
  /// in its `previous_status`, hold record cleared.
  Future<BranchTransferTripTask> resumeTransferTrip(int id) async {
    final response = await _client.post(
      ApiEndpoints.courierTransferTripResume(id),
    );
    return BranchTransferTripTask.fromJson(_transferTripJson(_asMap(response)));
  }

  Map<String, dynamic> _transferTripJson(Map<String, dynamic> map) {
    for (final key in const ['transfer_trip', 'trip', 'task', 'data']) {
      final value = map[key];
      if (value is Map) return Map<String, dynamic>.from(value);
    }
    if (map.containsKey('status')) return map;
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
    );
  }

  /// POST /shipments/{id}/verify-delivery — final confirmation with
  /// the recipient's code (assigned delivery courier only).
  Future<DeliveryTask> verifyDelivery(int id, String code) async {
    final response = await _client.post(
      ApiEndpoints.verifyDelivery(id),
      data: {'code': code},
    );
    return DeliveryTask.fromJson(_shipmentJson(_asMap(response)));
  }

  Map<String, dynamic> _shipmentJson(Map<String, dynamic> map) {
    final shipment = map['shipment'] ?? map['task'];
    if (shipment is Map) return Map<String, dynamic>.from(shipment);
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
    );
  }

  Map<String, dynamic> _asMap(Object? response) {
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
    );
  }
}
