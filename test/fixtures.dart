import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_delivery/core/constants/app_enums.dart';
import 'package:ydan_biad_delivery/core/errors/failure.dart';
import 'package:ydan_biad_delivery/core/storage/cache_helper.dart';
import 'package:ydan_biad_delivery/core/utils/result.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/data/datasources/courier_task_store.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/delivery_task.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/shipment_price_breakdown.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/repositories/courier_repository.dart';
import 'package:ydan_biad_delivery/l10n/app_localizations.dart';

/// A pickup task exactly as `GET /courier/tasks/{id}` returns it
/// BEFORE branch receipt (pre-receipt model): no sender branch, no
/// weight and no price yet — all null, never fabricated.
Map<String, dynamic> pickupTaskJson() => {
  'id': 12525,
  'tracking_number': 'YB-12525',
  'status': 'awaiting_pickup',
  'task_kind': 'pickup',
  'pickup_courier_id': 7,
  'delivery_courier_id': null,
  'recipient_name': 'محمد الحداد',
  'recipient_phone': '777123456',
  'recipient_alt_phone': null,
  'sender_name': 'عبدالله جعفر',
  'sender_phone': '711222333',
  'pickup_person': 'عبدالله جعفر',
  'pickup_area_name': 'صنعاء - حراز',
  'pickup_address': 'شارع حدة، جوار سوبر ماركت المدينة',
  'pickup_latitude': 15.3694,
  'pickup_longitude': 44.1910,
  'sender_branch': null,
  'receiver_branch': {'id': 2, 'name': 'تعز'},
  'total_weight': null,
  'total_price': null,
  'delivery_fee': null,
  'parcels_count': 3,
  'notes': null,
  'schedule': {
    'schedule_type': 'pickup',
    'scheduled_date': '2026-12-04',
    'time_slot': 'morning',
    'notes': null,
  },
  'parcels': [
    {
      'id': 1,
      'type_code': 'electronics',
      'description': 'هاتف محمول',
      'item_count': 1,
      'weight': null,
      'is_fragile': true,
      'has_chemicals': false,
      'sensitivity_level': 1,
      'verified_at': null,
    },
    {
      'id': 2,
      'type_code': 'clothes',
      'description': 'ملابس شتوية',
      'item_count': 3,
      'weight': null,
      'is_fragile': false,
      'has_chemicals': false,
      'sensitivity_level': 0,
      'verified_at': null,
    },
    {
      'id': 3,
      'type_code': 'documents',
      'description': 'أوراق رسمية',
      'item_count': 1,
      'weight': null,
      'is_fragile': false,
      'has_chemicals': false,
      'sensitivity_level': 0,
      'verified_at': null,
    },
  ],
};

/// A delivery task as `GET /courier/tasks/{id}` returns it.
Map<String, dynamic> deliveryTaskJson({
  String status = 'at_destination_branch',
}) => {
  'id': 12526,
  'tracking_number': 'YB-12526',
  'status': status,
  'task_kind': 'delivery',
  'pickup_courier_id': null,
  'delivery_courier_id': 7,
  'recipient_name': 'عبدالله جعفر',
  'recipient_phone': '777987654',
  'recipient_alt_phone': null,
  'sender_branch': {'id': 1, 'name': 'صنعاء'},
  'receiver_branch': {'id': 2, 'name': 'تعز'},
  'total_weight': 1.2,
  'total_price': 2000,
  'delivery_fee': 500,
  'parcels_count': 1,
  'notes': null,
  'delivery_address': {
    'source': 'custom',
    'city': 'تعز',
    'district': 'الحوبان',
    'address_details': 'جوار الجامعة الوطنية',
    'latitude': 13.5789,
    'longitude': 44.0213,
  },
  'schedule': {
    'schedule_type': 'delivery',
    'scheduled_date': '2026-12-04',
    'time_slot': 'afternoon',
    'notes': null,
  },
  'parcels': [
    {
      'id': 9,
      'type_code': 'parcel',
      'description': 'طرد عام',
      'item_count': 1,
      'weight': 1.2,
      'is_fragile': false,
      'has_chemicals': false,
      'sensitivity_level': 0,
      'verified_at': '2026-12-03T10:00:00.000000Z',
    },
  ],
};

DeliveryTask pickupTask() => DeliveryTask.fromJson(pickupTaskJson());

/// The same pickup AFTER the courier weighed it and verify-pickup
/// recorded the actual weight: weight + calculated price exist,
/// the sender branch is still null until branch receipt.
Map<String, dynamic> weighedPickupTaskJson({double totalWeight = 6.8}) {
  final json = pickupTaskJson();
  json['status'] = 'to_source_branch';
  json['total_weight'] = totalWeight;
  json['total_price'] = 4500;
  return json;
}

DeliveryTask weighedPickupTask({double totalWeight = 6.8}) =>
    DeliveryTask.fromJson(weighedPickupTaskJson(totalWeight: totalWeight));
DeliveryTask deliveryTask({String status = 'at_destination_branch'}) =>
    DeliveryTask.fromJson(deliveryTaskJson(status: status));

/// In-memory [CourierRepository] for widget tests: serves the
/// fixture tasks, records the mutating calls, and can be told to
/// fail the list call.
class FakeCourierRepository implements CourierRepository {
  FakeCourierRepository({
    List<DeliveryTask>? tasks,
    List<BranchTransferTripTask>? transferTrips,
  }) : seedTasks = tasks ?? [pickupTask(), deliveryTask()],
       seedTransferTrips = transferTrips ?? const [];

  final List<DeliveryTask> seedTasks;
  List<BranchTransferTripTask> seedTransferTrips;
  Failure? listFailure;

  Failure? pricePreviewFailure;
  double? pricePreviewWeightKg;
  String? verifyPickupCode;
  int? verifyPickupId;
  double? verifyPickupActualWeightKg;
  List<ParcelWeightEntry>? pricePreviewParcelWeights;
  List<ParcelWeightEntry>? verifyPickupParcelWeights;
  int? startDeliveryId;
  String? verifyDeliveryCode;
  int? verifyDeliveryId;
  Failure? holdFailure;
  Failure? resumeFailure;
  final List<int> heldTaskIds = [];
  final List<String?> heldTaskReasons = [];
  final List<int> resumedTaskIds = [];
  final List<int> heldTripIds = [];
  final List<String?> heldTripReasons = [];
  final List<int> resumedTripIds = [];

  @override
  Future<Result<CourierTaskPage>> tasks({
    CourierTaskKind? kind,
    ShipmentStatus? status,
    int page = 1,
  }) async {
    if (listFailure != null) return ResultFailure(listFailure!);
    final filtered = [
      for (final t in seedTasks)
        if (kind == null || t.kind == kind) t,
    ];
    return Success(
      CourierTaskPage(
        items: filtered,
        transferTrips: seedTransferTrips,
        counts: {
          'all': seedTasks.length,
          'pickup': seedTasks.where((t) => t.isPickup).length,
          'delivery': seedTasks.where((t) => !t.isPickup).length,
        },
        currentPage: 1,
        lastPage: 1,
        total: filtered.length + seedTransferTrips.length,
      ),
    );
  }

  @override
  Future<Result<DeliveryTask>> task(int id) async {
    final found = seedTasks.where((t) => t.id == id);
    if (found.isEmpty) {
      return const ResultFailure(ServerFailure('المهمة غير موجودة'));
    }
    return Success(found.first);
  }

  @override
  Future<Result<ShipmentPriceBreakdown>> pricePreview(
    DeliveryTask task,
    double actualWeightKg, {
    List<ParcelWeightEntry>? parcelWeights,
  }) async {
    pricePreviewWeightKg = actualWeightKg;
    pricePreviewParcelWeights = parcelWeights;
    if (pricePreviewFailure != null) {
      return ResultFailure(pricePreviewFailure!);
    }
    // Mirrors the backend preview for a route with no price row:
    // default 500/kg weight charge + 400 home-pickup fee =
    // shipment price; home delivery not requested yet.
    final weightCharge = (500 * actualWeightKg).round();
    return Success(
      ShipmentPriceBreakdown(
        senderBranchName: task.senderBranchName,
        receiverBranchName: task.receiverBranchName,
        totalWeightKg: actualWeightKg,
        parcelCount: task.parcelCount,
        shipmentPriceRial: weightCharge + 400,
        deliveryPriceRial: null,
        totalRial: weightCharge + 400,
        pricePerKgRial: 500,
        weightChargeRial: weightCharge,
        pickupFeeRial: 400,
      ),
    );
  }

  @override
  Future<Result<PickupVerificationResult>> verifyPickup(
    int id,
    String code, {
    double? actualWeightKg,
    List<ParcelWeightEntry>? parcelWeights,
  }) async {
    verifyPickupId = id;
    verifyPickupCode = code;
    verifyPickupActualWeightKg = actualWeightKg;
    verifyPickupParcelWeights = parcelWeights;
    if (code != '123456') {
      return const ResultFailure(ServerFailure('رمز التحقق غير صحيح'));
    }
    return Success(
      PickupVerificationResult(
        // Phase 8: verify-pickup returns the SAME pickup code the
        // sender gave the courier — no BR- prefix, no new code.
        // Backend records the sent actual weight and calculates
        // the price from it; sender branch stays null.
        task: weighedPickupTask(totalWeight: actualWeightKg ?? 6.8),
        branchConfirmationCode: code,
      ),
    );
  }

  @override
  Future<Result<DeliveryTask>> startDelivery(int id) async {
    startDeliveryId = id;
    return Success(deliveryTask(status: 'out_for_delivery'));
  }

  DeliveryTask _withStatus(
    DeliveryTask task,
    String status, {
    String? previousStatus,
    String? holdReason,
  }) {
    final json = task.toJson();
    json['status'] = status;
    json['previous_status'] = previousStatus;
    json['held_at'] = previousStatus == null
        ? null
        : DateTime.now().toIso8601String();
    json['hold_reason'] = holdReason;
    json['updated_at'] = DateTime.now().toIso8601String();
    return DeliveryTask.fromJson(json);
  }

  void _replaceTask(DeliveryTask updated) {
    final index = seedTasks.indexWhere((t) => t.id == updated.id);
    if (index >= 0) seedTasks[index] = updated;
  }

  @override
  Future<Result<DeliveryTask>> holdTask(int id, {String? reason}) async {
    if (holdFailure != null) return ResultFailure(holdFailure!);
    heldTaskIds.add(id);
    heldTaskReasons.add(reason);
    final task = seedTasks.firstWhere((t) => t.id == id);
    final updated = _withStatus(
      task,
      'on_hold',
      previousStatus: task.status.value,
      holdReason: (reason == null || reason.trim().isEmpty)
          ? null
          : reason.trim(),
    );
    _replaceTask(updated);
    return Success(updated);
  }

  @override
  Future<Result<DeliveryTask>> resumeTask(int id) async {
    if (resumeFailure != null) return ResultFailure(resumeFailure!);
    resumedTaskIds.add(id);
    final task = seedTasks.firstWhere((t) => t.id == id);
    final updated = _withStatus(
      task,
      task.previousStatus?.value ?? 'awaiting_pickup',
    );
    _replaceTask(updated);
    return Success(updated);
  }

  BranchTransferTripTask _tripWithStatus(
    BranchTransferTripTask trip,
    String status, {
    String? previousStatus,
    String? holdReason,
  }) {
    final json = trip.toJson();
    json['status'] = status;
    json['previous_status'] = previousStatus;
    json['held_at'] = previousStatus == null
        ? null
        : DateTime.now().toIso8601String();
    json['hold_reason'] = holdReason;
    json['updated_at'] = DateTime.now().toIso8601String();
    return BranchTransferTripTask.fromJson(json);
  }

  void _replaceTrip(BranchTransferTripTask updated) {
    final index = seedTransferTrips.indexWhere((t) => t.id == updated.id);
    if (index >= 0) {
      seedTransferTrips = [...seedTransferTrips]..[index] = updated;
    }
  }

  @override
  Future<Result<BranchTransferTripTask>> holdTransferTrip(
    int id, {
    String? reason,
  }) async {
    if (holdFailure != null) return ResultFailure(holdFailure!);
    heldTripIds.add(id);
    heldTripReasons.add(reason);
    final trip = seedTransferTrips.firstWhere((t) => t.id == id);
    final updated = _tripWithStatus(
      trip,
      'on_hold',
      previousStatus: trip.status,
      holdReason: (reason == null || reason.trim().isEmpty)
          ? null
          : reason.trim(),
    );
    _replaceTrip(updated);
    return Success(updated);
  }

  @override
  Future<Result<BranchTransferTripTask>> resumeTransferTrip(int id) async {
    if (resumeFailure != null) return ResultFailure(resumeFailure!);
    resumedTripIds.add(id);
    final trip = seedTransferTrips.firstWhere((t) => t.id == id);
    final updated = _tripWithStatus(trip, trip.previousStatus ?? 'scheduled');
    _replaceTrip(updated);
    return Success(updated);
  }

  @override
  Future<Result<DeliveryTask>> verifyDelivery(int id, String code) async {
    verifyDeliveryId = id;
    verifyDeliveryCode = code;
    if (code != '654321') {
      return const ResultFailure(ServerFailure('رمز التحقق غير صحيح'));
    }
    return Success(deliveryTask(status: 'delivered'));
  }
}

/// A fresh [CourierTaskStore] over cleared mock preferences, so
/// each test starts with no favorites, no progress and no cache.
Future<CourierTaskStore> testTaskStore() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  return CourierTaskStore(CacheHelper(prefs));
}

/// Wraps a screen the way the real app does: Arabic locale, RTL,
/// gen-l10n delegates, brand-ish MaterialApp.
Widget wrapScreen(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: child,
);
