import '../../../../core/constants/app_enums.dart';
import '../../../../l10n/app_localizations.dart';

/// One parcel inside a courier task, parsed from the backend's
/// `ParcelResource` (`GET /courier/tasks/{id}` → `shipment.parcels`).
class DeliveryParcel {
  const DeliveryParcel({
    required this.id,
    required this.typeCode,
    required this.description,
    required this.itemCount,
    required this.weightKg,
    this.isFragile = false,
    this.hasChemicals = false,
    this.sensitivityLevel = 0,
    this.verifiedAt,
  });

  final int id;

  /// Backend `type_code` (documents, electronics, clothes, …).
  final String typeCode;
  final String description;
  final int itemCount;

  /// The weight declared for this parcel (kg) — the weights screen
  /// starts from it and lets the courier correct it.
  final double weightKg;
  final bool isFragile;
  final bool hasChemicals;
  final int sensitivityLevel;
  final DateTime? verifiedAt;

  double get initialWeightKg => weightKg;

  bool get isVerified => verifiedAt != null;

  /// Round-trip for the on-device task cache (favorites / past
  /// tasks): the backend list only returns current tasks, so tasks
  /// that left the list are kept locally from their last response.
  Map<String, dynamic> toJson() => {
    'id': id,
    'type_code': typeCode,
    'description': description,
    'item_count': itemCount,
    'weight': weightKg,
    'is_fragile': isFragile,
    'has_chemicals': hasChemicals,
    'sensitivity_level': sensitivityLevel,
    'verified_at': verifiedAt?.toIso8601String(),
  };

  /// Arabic display label for [typeCode] — the flow screens shipped
  /// with inline Arabic and keep using this getter.
  String get typeLabel => switch (typeCode) {
    'documents' => 'مستندات',
    'electronics' => 'إلكترونيات',
    'clothes' => 'ملابس',
    'food' => 'أغذية',
    'medicine' => 'أدوية',
    'books' => 'كتب',
    'cosmetics' => 'عناية وتجميل',
    'toys' => 'ألعاب',
    'furniture' => 'أثاث',
    'parcel' => 'طرد عام',
    _ => 'أخرى',
  };

  /// Localized display label for [typeCode] (gen-l10n screens).
  String typeLabelFor(AppLocalizations l10n) => switch (typeCode) {
    'documents' => l10n.parcelTypeDocuments,
    'parcel' => l10n.parcelTypeParcel,
    'electronics' => l10n.parcelTypeElectronics,
    'clothes' => l10n.parcelTypeClothes,
    'food' => l10n.parcelTypeFood,
    'medicine' => l10n.parcelTypeMedicine,
    'books' => l10n.parcelTypeBooks,
    'cosmetics' => l10n.parcelTypeCosmetics,
    'toys' => l10n.parcelTypeToys,
    'furniture' => l10n.parcelTypeFurniture,
    _ => l10n.parcelTypeOther,
  };

  factory DeliveryParcel.fromJson(Map<String, dynamic> json) {
    return DeliveryParcel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      typeCode: json['type_code']?.toString() ?? 'other',
      description: json['description']?.toString() ?? '',
      itemCount: (json['item_count'] as num?)?.toInt() ?? 1,
      weightKg: (json['weight'] as num?)?.toDouble() ?? 0,
      isFragile: json['is_fragile'] == true,
      hasChemicals: json['has_chemicals'] == true,
      sensitivityLevel: (json['sensitivity_level'] as num?)?.toInt() ?? 0,
      verifiedAt: DateTime.tryParse(json['verified_at']?.toString() ?? ''),
    );
  }
}

/// A courier task: one shipment assigned to the signed-in courier,
/// either for pickup from the sender or for final delivery to the
/// recipient. Parsed from the backend's `ShipmentResource` as returned
/// by `GET /courier/tasks` and `GET /courier/tasks/{id}`.
class DeliveryTask {
  const DeliveryTask({
    required this.id,
    required this.trackingNumber,
    required this.status,
    required this.kind,
    required this.recipientName,
    required this.recipientPhone,
    required this.addressCity,
    required this.addressDetails,
    required this.totalPriceRial,
    required this.totalWeightKg,
    required this.parcels,
    this.recipientAltPhone,
    this.pickupPerson,
    this.latitude,
    this.longitude,
    this.deliveryDateLabel = '',
    this.timeSlot,
    this.senderBranchName,
    this.receiverBranchName,
    this.deliveryFeeRial,
    this.parcelsCount,
    this.notes,
  });

  final int id;
  final String trackingNumber;
  final ShipmentStatus status;
  final CourierTaskKind kind;

  final String recipientName;
  final String recipientPhone;
  final String? recipientAltPhone;

  /// The person physically present at pickup (sender side).
  final String? pickupPerson;

  /// City / area line and street details of the address relevant to
  /// this task's leg (pickup address for pickups, the home-delivery
  /// address for deliveries).
  final String addressCity;
  final String addressDetails;
  final double? latitude;
  final double? longitude;

  final String deliveryDateLabel;

  /// Raw backend slot value: morning | afternoon | evening.
  final String? timeSlot;

  final String? senderBranchName;
  final String? receiverBranchName;

  /// System total the customer pays (﷼), from `total_price`.
  final int totalPriceRial;

  /// Home-delivery fee (﷼) when one was charged, from `delivery_fee`.
  final int? deliveryFeeRial;

  final double totalWeightKg;
  final List<DeliveryParcel> parcels;

  /// Parcel count when the parcels themselves were not loaded
  /// (task list responses carry `parcels_count` only).
  final int? parcelsCount;
  final String? notes;

  bool get isPickup => kind == CourierTaskKind.pickup;

  int get parcelCount =>
      parcels.isNotEmpty ? parcels.length : (parcelsCount ?? 0);

  bool get hasCoordinates => latitude != null && longitude != null;

  /// Round-trip for the on-device task cache — the same keys
  /// [DeliveryTask.fromJson] reads, so a cached task parses back
  /// exactly like a fresh API response.
  Map<String, dynamic> toJson() => {
    'id': id,
    'tracking_number': trackingNumber,
    'status': status.value,
    'task_kind': kind.value,
    'recipient_name': recipientName,
    'recipient_phone': recipientPhone,
    'recipient_alt_phone': recipientAltPhone,
    'pickup_person': pickupPerson,
    'pickup_area_name': isPickup ? addressCity : null,
    'pickup_address': isPickup ? addressDetails : null,
    'pickup_latitude': isPickup ? latitude : null,
    'pickup_longitude': isPickup ? longitude : null,
    'delivery_address': isPickup
        ? null
        : {
            'city': addressCity,
            'district': '',
            'address_details': addressDetails,
            'latitude': latitude,
            'longitude': longitude,
          },
    'schedule': {
      'scheduled_date': deliveryDateLabel,
      'time_slot': timeSlot,
    },
    'sender_branch': senderBranchName == null
        ? null
        : {'name': senderBranchName},
    'receiver_branch': receiverBranchName == null
        ? null
        : {'name': receiverBranchName},
    'total_price': totalPriceRial,
    'delivery_fee': deliveryFeeRial,
    'total_weight': totalWeightKg,
    'parcels': [for (final p in parcels) p.toJson()],
    'parcels_count': parcelsCount ?? parcels.length,
    'notes': notes,
  };

  /// «صنعاء - تعز» style route from the two branch names.
  String get routeLabel {
    final from = senderBranchName ?? '';
    final to = receiverBranchName ?? '';
    if (from.isEmpty) return to;
    if (to.isEmpty) return from;
    return '$from - $to';
  }

  int get totalFeeRial => totalPriceRial;

  String parcelsSummaryLabel(AppLocalizations l10n) =>
      parcels.map((p) => p.typeLabelFor(l10n)).toSet().join(' - ');

  /// Badge text for this task's shipment status, using Ahmed's
  /// status labels exactly (localized where the app has a locale).
  String statusLabel(AppLocalizations l10n) => switch (status) {
    ShipmentStatus.awaitingPickup => l10n.statusAwaitingPickup,
    ShipmentStatus.toSourceBranch => l10n.statusToSourceBranch,
    ShipmentStatus.atSourceBranch => l10n.statusAtSourceBranch,
    ShipmentStatus.inTransit => l10n.statusInTransit,
    ShipmentStatus.atDestinationBranch => l10n.statusAtDestinationBranch,
    ShipmentStatus.outForDelivery => l10n.statusOutForDelivery,
    ShipmentStatus.delivered => l10n.statusDelivered,
    ShipmentStatus.cancelled => l10n.statusCancelled,
    ShipmentStatus.onHold => l10n.statusOnHold,
  };

  String timeSlotLabel(AppLocalizations l10n) => switch (timeSlot) {
    'morning' => l10n.slotMorning,
    'afternoon' => l10n.slotAfternoon,
    'evening' => l10n.slotEvening,
    _ => '',
  };

  factory DeliveryTask.fromJson(
    Map<String, dynamic> json, {
    CourierTaskKind? kindOverride,
  }) {
    final kind =
        kindOverride ??
        CourierTaskKind.fromValue(json['task_kind']) ??
        CourierTaskKind.pickup;

    final rawParcels = json['parcels'];
    final parcels = rawParcels is List
        ? rawParcels
              .whereType<Map>()
              .map(
                (e) => DeliveryParcel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
        : const <DeliveryParcel>[];

    String? branchName(String key) {
      final branch = json[key];
      if (branch is Map) return branch['name']?.toString();
      return null;
    }

    // The address of this leg: pickup fields for pickups, the
    // home-delivery snapshot for deliveries.
    var city = '';
    var details = '';
    double? lat;
    double? lng;
    if (kind == CourierTaskKind.pickup) {
      city =
          json['pickup_area_name']?.toString() ??
          json['pickup_branch_name']?.toString() ??
          branchName('sender_branch') ??
          '';
      details = json['pickup_address']?.toString() ?? '';
      lat = (json['pickup_latitude'] as num?)?.toDouble();
      lng = (json['pickup_longitude'] as num?)?.toDouble();
    } else {
      final address = json['delivery_address'];
      if (address is Map) {
        final cityName = address['city']?.toString() ?? '';
        final district = address['district']?.toString() ?? '';
        city = [cityName, district].where((s) => s.isNotEmpty).join(' - ');
        details = address['address_details']?.toString() ?? '';
        lat = (address['latitude'] as num?)?.toDouble();
        lng = (address['longitude'] as num?)?.toDouble();
      }
      if (city.isEmpty) city = branchName('receiver_branch') ?? '';
    }

    final schedule = json['schedule'];
    final scheduleMap = schedule is Map
        ? Map<String, dynamic>.from(schedule)
        : null;

    return DeliveryTask(
      id: (json['id'] as num?)?.toInt() ?? 0,
      trackingNumber: json['tracking_number']?.toString() ?? '',
      status:
          ShipmentStatus.fromValue(json['status']) ??
          ShipmentStatus.awaitingPickup,
      kind: kind,
      recipientName: json['recipient_name']?.toString() ?? '',
      recipientPhone: json['recipient_phone']?.toString() ?? '',
      recipientAltPhone: json['recipient_alt_phone']?.toString(),
      pickupPerson: json['pickup_person']?.toString(),
      addressCity: city,
      addressDetails: details,
      latitude: lat,
      longitude: lng,
      deliveryDateLabel:
          scheduleMap?['scheduled_date']?.toString() ??
          (json['expected_delivery_at']?.toString().split('T').first ?? ''),
      timeSlot: scheduleMap?['time_slot']?.toString(),
      senderBranchName: branchName('sender_branch'),
      receiverBranchName: branchName('receiver_branch'),
      totalPriceRial: ((json['total_price'] as num?)?.toDouble() ?? 0).round(),
      deliveryFeeRial: json['delivery_fee'] == null
          ? null
          : ((json['delivery_fee'] as num).toDouble()).round(),
      totalWeightKg: (json['total_weight'] as num?)?.toDouble() ?? 0,
      parcels: parcels,
      parcelsCount: (json['parcels_count'] as num?)?.toInt(),
      notes: json['notes']?.toString(),
    );
  }
}

/// The outcome of a successful pickup verification: the updated task
/// plus the branch handover code the courier gives the branch
/// employee when handing the shipment over.
class PickupVerificationResult {
  const PickupVerificationResult({
    required this.task,
    required this.branchConfirmationCode,
  });

  final DeliveryTask task;
  final String branchConfirmationCode;
}

/// One page of the courier task list, with the per-kind counters the
/// backend returns next to `data` (`counts: {all, pickup, delivery}`).
class CourierTaskPage {
  const CourierTaskPage({
    required this.items,
    required this.counts,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<DeliveryTask> items;
  final Map<String, int> counts;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;
  int get pickupCount => counts['pickup'] ?? 0;
  int get deliveryCount => counts['delivery'] ?? 0;
}
