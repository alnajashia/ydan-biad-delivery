import '../../../../core/constants/app_enums.dart';
import '../../../../core/reference/reference_data.dart';
import '../../../../core/utils/number_parsing.dart';
import '../../../../l10n/app_localizations.dart';
import 'branch_transfer_trip_task.dart';

export 'branch_transfer_trip_task.dart';

/// One parcel inside a courier task, parsed from the backend's
/// `ParcelResource` (`GET /courier/tasks/{id}` → `shipment.parcels`).
class DeliveryParcel {
  const DeliveryParcel({
    required this.id,
    required this.typeCode,
    this.typeName,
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

  /// Live catalog name for a custom type, when the backend
  /// sends one — a custom type must not collapse to «أخرى».
  final String? typeName;
  final String description;
  final int itemCount;

  /// Actual weight of this parcel (kg), or null while it has not
  /// been weighed yet («لم يوزن بعد») — never a fabricated 0/1 kg.
  final double? weightKg;
  final bool isFragile;
  final bool hasChemicals;
  final int sensitivityLevel;
  final DateTime? verifiedAt;

  double? get initialWeightKg => weightKg;

  /// This parcel with the weight/verification knowledge of
  /// [other] (the same parcel from another copy of the task): a
  /// weighed copy is never overwritten by an unweighed one.
  DeliveryParcel mergedWith(DeliveryParcel other) {
    if (other.id != id) return this;
    return DeliveryParcel(
      id: id,
      typeCode: typeCode,
      typeName: typeName ?? other.typeName,
      description: description.isNotEmpty ? description : other.description,
      itemCount: itemCount,
      weightKg: weightKg ?? other.weightKg,
      isFragile: isFragile || other.isFragile,
      hasChemicals: hasChemicals || other.hasChemicals,
      sensitivityLevel: sensitivityLevel,
      verifiedAt: verifiedAt ?? other.verifiedAt,
    );
  }

  bool get isVerified => verifiedAt != null;

  /// «2.50 كجم», or «لم يوزن بعد» while this parcel is unweighed.
  String weightLabelFor(AppLocalizations l10n) {
    final weight = weightKg;
    if (weight == null) return l10n.notWeighedYet;
    return l10n.kgValue(weight.toStringAsFixed(2));
  }

  /// Round-trip for the on-device task cache (favorites / past
  /// tasks): the backend list only returns current tasks, so tasks
  /// that left the list are kept locally from their last response.
  Map<String, dynamic> toJson() => {
    'id': id,
    'type_code': typeCode,
    'type_name': typeName,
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
  String get typeLabel =>
      (typeName?.trim().isNotEmpty ?? false) ? typeName!.trim() : _typeLabel;

  String get _typeLabel => switch (typeCode) {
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
  String typeLabelFor(AppLocalizations l10n) =>
      (typeName?.trim().isNotEmpty ?? false)
      ? typeName!.trim()
      : _typeLabelFor(l10n);

  String _typeLabelFor(AppLocalizations l10n) => switch (typeCode) {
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
      id: parseBackendInt(json['id'] ?? json['parcel_id']) ?? 0,
      typeCode:
          (json['type_code'] ?? json['type'] ?? json['parcel_type'])
              ?.toString() ??
          'other',
      typeName:
          (json['type_name'] ??
                  json['type_name_ar'] ??
                  json['parcel_type_name'])
              ?.toString(),
      description: json['description']?.toString() ?? '',
      itemCount:
          parseBackendInt(
            json['item_count'] ?? json['items_count'] ?? json['quantity'],
          ) ??
          1,
      // Multi-key, decimal-string tolerant («2.50»): a real parcel
      // weight must never drop to «لم يوزن بعد» over its key/shape.
      // Null (or a stale cached 0) means not weighed yet.
      weightKg: _firstPositive(json, const [
        'weight',
        'weight_kg',
        'actual_weight',
        'parcel_weight',
        'total_weight',
      ]),
      isFragile: json['is_fragile'] == true,
      hasChemicals: json['has_chemicals'] == true,
      sensitivityLevel: parseBackendInt(json['sensitivity_level']) ?? 0,
      verifiedAt: DateTime.tryParse(json['verified_at']?.toString() ?? ''),
    );
  }
}

/// One parcel's courier-weighed weight, sent to the backend as
/// `parcel_weights: [{parcel_id, weight}]` with price-preview and
/// verify-pickup (the backend records each parcel's weight and
/// derives the shipment total from their sum).
class ParcelWeightEntry {
  const ParcelWeightEntry({required this.parcelId, required this.weightKg});

  final int parcelId;
  final double weightKg;

  Map<String, dynamic> toJson() => {
    'parcel_id': parcelId,
    'weight': roundWeightKg(weightKg),
  };
}

/// The result of the parcel-weights screen: every parcel's real
/// weight plus their (2-decimal) total.
class ParcelWeightsResult {
  const ParcelWeightsResult({required this.entries});

  final List<ParcelWeightEntry> entries;

  double get totalWeightKg =>
      roundWeightKg(entries.fold(0.0, (sum, e) => sum + e.weightKg));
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
    this.shipmentPriceRial,
    required this.parcels,
    this.recipientAltPhone,
    this.senderName,
    this.senderPhone,
    this.pickupPerson,
    this.latitude,
    this.longitude,
    this.deliveryDateLabel = '',
    this.timeSlot,
    this.senderBranchName,
    this.receiverBranchName,
    this.deliveryFeeRial,
    this.homeDeliveryPrepaidFeeRial,
    this.homeDeliveryPrepaidBySender = false,
    this.parcelsCount,
    this.notes,
    this.branchConfirmationCode,
    this.updatedAt,
    this.previousStatus,
    this.heldAt,
    this.holdReason,
  });

  final int id;
  final String trackingNumber;
  final ShipmentStatus status;
  final CourierTaskKind kind;

  final String recipientName;
  final String recipientPhone;
  final String? recipientAltPhone;

  /// The sender (the customer who created the shipment), from the
  /// backend's `sender_name` / `sender_phone`. Null while the
  /// backend response does not carry them — a pickup task must
  /// then say the sender's number is missing, never silently
  /// contact the recipient instead.
  final String? senderName;
  final String? senderPhone;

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
  /// Null until the actual weight is recorded and the backend
  /// calculates it («لم يحسب بعد») — never a fabricated 0.
  final int? totalPriceRial;

  /// Explicit shipment-price component (﷼) when the backend sends
  /// one (`shipment_price`); otherwise [totalPriceRial] itself is
  /// the shipment price.
  final int? shipmentPriceRial;

  /// «رسوم التوصيل إلى المنزل» (﷼) from `home_delivery_fee`
  /// (district price, else city price — Ahmed, 2026-12-28);
  /// null until home delivery is requested/priced.
  final int? deliveryFeeRial;

  /// Amount the sender prepaid (included in [totalPriceRial]);
  /// null until weighed/priced.
  final int? homeDeliveryPrepaidFeeRial;

  /// Sender prepaid the fee at creation/edit: the recipient
  /// pays 0 on delivery («مدفوعة من المرسل»); otherwise the
  /// recipient pays [deliveryFeeRial] himself.
  final bool homeDeliveryPrepaidBySender;

  /// Total actual weight (kg) from `total_weight`, or null while
  /// the shipment has not been weighed («لم يوزن بعد»).
  final double? totalWeightKg;
  final List<DeliveryParcel> parcels;

  /// Parcel count when the parcels themselves were not loaded
  /// (task list responses carry `parcels_count` only).
  final int? parcelsCount;
  final String? notes;

  /// The code the courier gives the branch employee — the SAME
  /// customer pickup code. The backend sends it only to the
  /// assigned pickup courier while the shipment is on its way
  /// to the source branch, so reopening it shows the summary
  /// with the code instead of restarting the pickup stages
  /// (Ahmed 2026-12-27). Null before pickup / after receipt.
  final String? branchConfirmationCode;

  /// Backend `updated_at` when sent — the stale-copy guard: a
  /// list response that started before verify-pickup must not
  /// overwrite the weighed copy it lands after.
  final DateTime? updatedAt;

  /// Hold record while the task is «معلقة» (`on_hold`): the
  /// status it returns to on resume, when it was held, and the
  /// optional reason the carrier gave. Null while not held.
  final ShipmentStatus? previousStatus;
  final DateTime? heldAt;
  final String? holdReason;

  bool get isOnHold => status == ShipmentStatus.onHold;

  /// «تعليق» only while «لم تُنجز» / «قيد الإنجاز» (a current
  /// task); «استئناف» only while «معلقة».
  bool get canHold => isCurrentTaskStatus(status) && !isOnHold;
  bool get canResume => isOnHold;

  /// Pickup confirmed and heading to the source branch: the
  /// details screen is a read-only summary, never the stages.
  bool get isCollectedPickup =>
      isPickup && status == ShipmentStatus.toSourceBranch;

  bool get isPickup => kind == CourierTaskKind.pickup;

  /// This task with any field it is missing filled from [other] —
  /// the same shipment as the courier already had it. The
  /// verify-pickup / start-delivery / verify-delivery responses
  /// carry the updated shipment WITHOUT its sender, branches or
  /// address relations loaded, so caching that response as-is
  /// erased the sender's name/number and the route from the
  /// courier's list (item 35). Weight, price and status always
  /// come from THIS (newer) copy; only absent fields fall back.
  DeliveryTask withFallbackFrom(DeliveryTask other) {
    if (other.id != id) return this;
    String? pick(String? mine, String? theirs) =>
        (mine?.trim().isNotEmpty ?? false) ? mine : theirs;
    return DeliveryTask(
      id: id,
      trackingNumber: pick(trackingNumber, other.trackingNumber) ?? '',
      status: status,
      kind: kind,
      recipientName: pick(recipientName, other.recipientName) ?? '',
      recipientPhone: pick(recipientPhone, other.recipientPhone) ?? '',
      recipientAltPhone: pick(recipientAltPhone, other.recipientAltPhone),
      senderName: pick(senderName, other.senderName),
      senderPhone: pick(senderPhone, other.senderPhone),
      pickupPerson: pick(pickupPerson, other.pickupPerson),
      addressCity: pick(addressCity, other.addressCity) ?? '',
      addressDetails: pick(addressDetails, other.addressDetails) ?? '',
      latitude: latitude ?? other.latitude,
      longitude: longitude ?? other.longitude,
      deliveryDateLabel: pick(deliveryDateLabel, other.deliveryDateLabel) ?? '',
      timeSlot: pick(timeSlot, other.timeSlot),
      senderBranchName: pick(senderBranchName, other.senderBranchName),
      receiverBranchName: pick(receiverBranchName, other.receiverBranchName),
      totalPriceRial: totalPriceRial ?? other.totalPriceRial,
      shipmentPriceRial: shipmentPriceRial ?? other.shipmentPriceRial,
      deliveryFeeRial: deliveryFeeRial ?? other.deliveryFeeRial,
      homeDeliveryPrepaidFeeRial:
          homeDeliveryPrepaidFeeRial ?? other.homeDeliveryPrepaidFeeRial,
      homeDeliveryPrepaidBySender:
          homeDeliveryPrepaidBySender || other.homeDeliveryPrepaidBySender,
      totalWeightKg: totalWeightKg ?? other.totalWeightKg,
      parcels: _mergedParcels(parcels, other.parcels),
      parcelsCount: parcelsCount ?? other.parcelsCount,
      notes: pick(notes, other.notes),
      // The verify-pickup response shipment may not carry the
      // code (it rides beside it); keep the known one only
      // while still heading to the branch.
      branchConfirmationCode: status == ShipmentStatus.toSourceBranch
          ? pick(branchConfirmationCode, other.branchConfirmationCode)
          : null,
      updatedAt: updatedAt ?? other.updatedAt,
      // The hold record belongs to the held state only: a
      // resumed copy must never resurrect the old reason, and a
      // held copy missing a field may fill it from the other
      // held copy.
      previousStatus: isOnHold
          ? (previousStatus ?? (other.isOnHold ? other.previousStatus : null))
          : null,
      heldAt: isOnHold
          ? (heldAt ?? (other.isOnHold ? other.heldAt : null))
          : null,
      holdReason: isOnHold
          ? pick(holdReason, other.isOnHold ? other.holdReason : null)
          : null,
    );
  }

  /// Parcels of two copies of the same task, merged by id: the
  /// weighed/verified knowledge of either copy survives, so a
  /// detail/list copy that predates weighing never erases the
  /// parcel weights the courier already recorded.
  static List<DeliveryParcel> _mergedParcels(
    List<DeliveryParcel> mine,
    List<DeliveryParcel> theirs,
  ) {
    if (mine.isEmpty) return theirs;
    if (theirs.isEmpty) return mine;
    final byId = {for (final p in theirs) p.id: p};
    final merged = [
      for (final p in mine)
        byId.containsKey(p.id) ? p.mergedWith(byId[p.id]!) : p,
    ];
    final mineIds = {for (final p in mine) p.id};
    merged.addAll(theirs.where((p) => !mineIds.contains(p.id)));
    return merged;
  }

  /// Whether this copy is a later state of the same shipment than
  /// [other]: a further-along status, a newer backend timestamp,
  /// or recorded weight/price/parcel weights where the other
  /// copy still has none. The stale-merge guard shared by the
  /// task store and the details screen.
  bool isNewerThan(DeliveryTask other) {
    if (other.id != id) return false;
    // Hold/resume moves sideways, not further along: timestamps
    // decide, never the status rank. A held copy stamped after
    // the other copy wins; a resumed copy stamped after the
    // hold wins over the held one.
    if (isOnHold != other.isOnHold) {
      final mineAt = heldAt ?? updatedAt;
      final theirsAt = other.heldAt ?? other.updatedAt;
      if (mineAt != null && theirsAt != null && mineAt != theirsAt) {
        return mineAt.isAfter(theirsAt);
      }
      if (isOnHold && heldAt != null && theirsAt == null) return true;
    }
    final rankMine = _statusRank(status);
    final rankTheirs = _statusRank(other.status);
    if (rankMine != rankTheirs) return rankMine > rankTheirs;
    final a = updatedAt;
    final b = other.updatedAt;
    if (a != null && b != null && a != b) return a.isAfter(b);
    if (totalWeightKg != null && other.totalWeightKg == null) return true;
    if (totalPriceRial != null && other.totalPriceRial == null) return true;
    final weighedMine = parcels.where((p) => p.weightKg != null).length;
    final weighedTheirs = other.parcels.where((p) => p.weightKg != null).length;
    if (weighedMine > weighedTheirs) return true;
    if (branchConfirmationCode != null &&
        other.branchConfirmationCode == null) {
      return true;
    }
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
    ShipmentStatus.cancelled => 6,
    // On hold can be entered and left; without a timestamp it
    // proves nothing about which copy is later.
    ShipmentStatus.onHold => 0,
  };

  /// The party the courier contacts on this leg: the SENDER on a
  /// pickup task, the RECIPIENT on a delivery task. The pickup
  /// name is the person physically present when known, else the
  /// sender's own name — never the recipient's.
  String get contactName => isPickup
      ? ((pickupPerson?.trim().isNotEmpty ?? false)
            ? pickupPerson!.trim()
            : (senderName?.trim() ?? ''))
      : recipientName;

  /// The phone of [contactName]'s party for this leg. Empty when
  /// the backend did not send it (e.g. no `sender_phone` yet) —
  /// callers show a plain "number not available" message instead
  /// of falling back to the other party's number.
  String get contactPhone =>
      isPickup ? (senderPhone?.trim() ?? '') : recipientPhone.trim();

  int get parcelCount =>
      parcels.isNotEmpty ? parcels.length : (parcelsCount ?? 0);

  /// Whether the parcel count is actually known — a shipment
  /// always has parcels, so an unknown count must read
  /// «غير متوفر بعد», never a fabricated «0 طرد».
  bool get parcelCountKnown => parcels.isNotEmpty || parcelsCount != null;

  String parcelCountLabelFor(AppLocalizations l10n) =>
      parcelCountKnown ? l10n.parcelsCount(parcelCount) : 'غير متوفر بعد';

  bool get hasCoordinates =>
      latitude != null &&
      longitude != null &&
      latitude != 0 &&
      longitude != 0 &&
      latitude!.abs() <= 90 &&
      longitude!.abs() <= 180;

  /// The shipment number shown to the courier: the tracking number,
  /// never the database id. Plain Arabic when the backend has not
  /// issued one yet.
  String get displayShipmentNumber => trackingNumber.trim().isNotEmpty
      ? trackingNumber.trim()
      : 'رمز الشحنة غير متوفر بعد';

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
    'sender_name': senderName,
    'sender_phone': senderPhone,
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
    'schedule': {'scheduled_date': deliveryDateLabel, 'time_slot': timeSlot},
    'sender_branch': senderBranchName == null
        ? null
        : {'name': senderBranchName},
    'receiver_branch': receiverBranchName == null
        ? null
        : {'name': receiverBranchName},
    'total_price': totalPriceRial,
    'shipment_price': shipmentPriceRial,
    'delivery_fee': deliveryFeeRial,
    'home_delivery_fee': deliveryFeeRial,
    'home_delivery_prepaid_fee': homeDeliveryPrepaidFeeRial,
    'home_delivery_prepaid_by_sender': homeDeliveryPrepaidBySender,
    'total_weight': totalWeightKg,
    'parcels': [for (final p in parcels) p.toJson()],
    // Never an invented 0: unknown count stays null in the cache.
    'parcels_count':
        parcelsCount ?? (parcels.isNotEmpty ? parcels.length : null),
    'notes': notes,
    'branch_confirmation_code': branchConfirmationCode,
    'updated_at': updatedAt?.toIso8601String(),
    'previous_status': previousStatus?.value,
    'held_at': heldAt?.toIso8601String(),
    'hold_reason': holdReason,
  };

  /// Labeled route, each branch named by its role so the two are
  /// never confused: «فرع الإرسال: لم تُسلَّم بعد ← فرع التسليم:
  /// تعز المدينة». Before branch receipt there is NO pickup branch
  /// yet — «لم تُسلَّم بعد» says so instead of inventing one, and
  /// the delivery branch is never read as the pickup branch.
  String routeLabelFor(AppLocalizations l10n) {
    final from = senderBranchName ?? l10n.notArrivedSenderBranchYet;
    final to = receiverBranchName ?? l10n.receiverBranchUnknown;
    return '${l10n.senderBranchLabel}: $from ← '
        '${l10n.receiverBranchLabel}: $to';
  }

  /// Pickup branch name, or «لم تُسلَّم بعد» while the
  /// shipment is still with the sender / on its way to the branch.
  /// Weighing at pickup never assigns a sender branch.
  String senderBranchLabelFor(AppLocalizations l10n) =>
      senderBranchName ?? l10n.notArrivedSenderBranchYet;

  /// «6.80 كجم», or «لم يوزن بعد» while unweighed.
  String totalWeightLabelFor(AppLocalizations l10n) {
    final weight = totalWeightKg;
    if (weight == null) return l10n.notWeighedYet;
    return l10n.kgValue(weight.toStringAsFixed(2));
  }

  /// «4,500 ريال», or «لم يحسب بعد» while the price is unknown.
  /// A real backend price is shown even when this copy carries
  /// no weight (e.g. a flat same-city price, or a response that
  /// priced the shipment without echoing the weight) — a missing
  /// weight never hides a calculated price.
  String totalPriceLabelFor(AppLocalizations l10n) {
    final price = totalPriceRial;
    if (price == null || price <= 0) {
      return l10n.priceNotCalculatedYet;
    }
    return l10n.rialValue(_groupThousands(price));
  }

  /// «رسوم التوصيل إلى المنزل» with its payer, for the task
  /// details: amount + «مدفوعة من المرسل» when the sender
  /// prepaid, else amount + «يدفعها المستلم عند الاستلام».
  /// Null while no fee is known and nothing was prepaid — the
  /// row then stays hidden instead of inventing 0/«مجاني».
  String? get homeDeliveryFeePayerLabel {
    final fee = deliveryFeeRial;
    if (homeDeliveryPrepaidBySender) {
      final prepaid = homeDeliveryPrepaidFeeRial;
      final amount = prepaid != null && prepaid > 0 ? prepaid : fee;
      return amount != null && amount > 0
          ? '${_groupThousands(amount)} ريال — مدفوعة من المرسل'
          : 'مدفوعة من المرسل';
    }
    if (fee == null || fee <= 0) return null;
    return '${_groupThousands(fee)} ريال — يدفعها المستلم عند الاستلام';
  }

  /// Final price — null («لم يحسب بعد») only when no positive
  /// total was sent; never a fabricated 0.
  int? get totalFeeRial {
    final price = totalPriceRial;
    if (price == null || price <= 0) return null;
    return price;
  }

  String parcelsSummaryLabel(AppLocalizations l10n) =>
      parcels.map((p) => p.typeLabelFor(l10n)).toSet().join(' - ');

  /// Badge text for this task's shipment status: the reference
  /// payload's label (GET /api/reference, cached offline) when it
  /// carries this code, else the localized built-in label.
  String statusLabel(AppLocalizations l10n) =>
      ReferenceLabels.shipment(
        status.value,
        english: l10n.localeName == 'en',
      ) ??
      switch (status) {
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
              .map((e) => DeliveryParcel.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : const <DeliveryParcel>[];

    // The sender rides as flat sender_name/sender_phone in
    // ShipmentResource; accept the nested customer/sender shapes
    // too so a backend shape change cannot silently drop the
    // number the courier must contact on a pickup.
    String? senderField(String flatKey, String nestedKey) {
      final flat = json[flatKey]?.toString().trim();
      if (flat != null && flat.isNotEmpty) return flat;
      final alias = json['customer_$nestedKey']?.toString().trim();
      if (alias != null && alias.isNotEmpty) return alias;
      for (final holderKey in ['customer', 'sender']) {
        final holder = json[holderKey];
        if (holder is Map) {
          final direct = holder[nestedKey]?.toString().trim();
          if (direct != null && direct.isNotEmpty) return direct;
          final user = holder['user'];
          if (user is Map) {
            final fromUser = (user[nestedKey] ?? user['full_name'])
                ?.toString()
                .trim();
            if (nestedKey == 'phone' && user[nestedKey] == null) continue;
            if (fromUser != null && fromUser.isNotEmpty) return fromUser;
          }
        }
      }
      return null;
    }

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
      // Pickup area only: before branch receipt there is no sender
      // branch, and it must never stand in for the pickup address.
      city = json['pickup_area_name']?.toString() ?? '';
      details = json['pickup_address']?.toString() ?? '';
      // The shipment's own pickup point first; when the customer
      // chose his saved «المنزل» address the point may ride on the
      // sender/customer record instead of the shipment (item 33:
      // the location page said «لا تتوفر إحداثيات» while the
      // previous page could show the sender's place). Accept every
      // shape the backend may send — never invent a point.
      lat = _firstDouble(json, const [
        'pickup_latitude',
        'sender_latitude',
        'customer_latitude',
        'latitude',
      ]);
      lng = _firstDouble(json, const [
        'pickup_longitude',
        'sender_longitude',
        'customer_longitude',
        'longitude',
      ]);
      if (lat == null || lng == null) {
        for (final holderKey in const [
          'pickup_address_snapshot',
          'sender_address',
          'customer_address',
          'saved_address',
          'customer',
          'sender',
        ]) {
          final holder = json[holderKey];
          if (holder is Map) {
            lat ??= _asDouble(holder['latitude']);
            lng ??= _asDouble(holder['longitude']);
            final nested = holder['address'];
            if (nested is Map) {
              lat ??= _asDouble(nested['latitude']);
              lng ??= _asDouble(nested['longitude']);
            }
          }
          if (lat != null && lng != null) break;
        }
      }
      // A half point is no point.
      if (lat == null || lng == null) {
        lat = null;
        lng = null;
      }
    } else {
      final address = json['delivery_address'];
      if (address is Map) {
        final cityName = address['city']?.toString() ?? '';
        final district = address['district']?.toString() ?? '';
        city = [cityName, district].where((s) => s.isNotEmpty).join(' - ');
        details = address['address_details']?.toString() ?? '';
        lat = _asDouble(address['latitude']);
        lng = _asDouble(address['longitude']);
      }
      if (city.isEmpty) city = branchName('receiver_branch') ?? '';
    }

    final schedule = json['schedule'];
    final scheduleMap = schedule is Map
        ? Map<String, dynamic>.from(schedule)
        : null;

    // Total weight: multi-key, decimal-string tolerant; when the
    // shipment total is absent but EVERY parcel carries a real
    // weight, the parcel sum IS the total. A partial parcel sum
    // is never dressed as the total («لم يوزن بعد» instead).
    final totalWeight =
        _firstPositive(json, const [
          'total_weight',
          'actual_weight',
          'total_weight_kg',
          'weight',
          'shipment_weight',
        ]) ??
        (parcels.isNotEmpty && parcels.every((p) => p.weightKg != null)
            ? roundWeightKg(parcels.fold(0.0, (sum, p) => sum + p.weightKg!))
            : null);

    return DeliveryTask(
      id: parseBackendInt(json['id']) ?? 0,
      trackingNumber: json['tracking_number']?.toString() ?? '',
      status:
          ShipmentStatus.fromValue(json['status']) ??
          ShipmentStatus.awaitingPickup,
      kind: kind,
      recipientName: json['recipient_name']?.toString() ?? '',
      recipientPhone: json['recipient_phone']?.toString() ?? '',
      recipientAltPhone: json['recipient_alt_phone']?.toString(),
      senderName: senderField('sender_name', 'name'),
      senderPhone: senderField('sender_phone', 'phone'),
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
      totalPriceRial: _positiveRial(json['total_price']),
      shipmentPriceRial: _positiveRial(
        json['shipment_price'] ?? json['shipping_price'],
      ),
      deliveryFeeRial: _nonNegativeRial(
        json['home_delivery_fee'] ??
            json['delivery_fee'] ??
            json['delivery_price'] ??
            json['delivery_charge'],
      ),
      homeDeliveryPrepaidFeeRial: _positiveRial(
        json['home_delivery_prepaid_fee'],
      ),
      homeDeliveryPrepaidBySender:
          json['home_delivery_prepaid_by_sender'] == true ||
          json['sender_pays_home_delivery'] == true ||
          json['home_delivery_paid_by_sender'] == true ||
          json['delivery_fee_prepaid_by_sender'] == true ||
          json['home_delivery_prepaid'] == true,
      totalWeightKg: totalWeight,
      parcels: parcels,
      // Zero is unknown, never a fabricated «0 طرد».
      parcelsCount: _positiveCount(
        json['parcels_count'] ?? json['parcel_count'] ?? json['parcelsCount'],
      ),
      notes: json['notes']?.toString(),
      branchConfirmationCode: () {
        final code = json['branch_confirmation_code']?.toString().trim();
        return (code == null || code.isEmpty) ? null : code;
      }(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      previousStatus: ShipmentStatus.fromValue(json['previous_status']),
      heldAt: DateTime.tryParse(json['held_at']?.toString() ?? ''),
      holdReason: () {
        final reason = json['hold_reason']?.toString().trim();
        return (reason == null || reason.isEmpty) ? null : reason;
      }(),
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
    this.transferTrips = const [],
    required this.counts,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    this.fromCache = false,
  });

  final List<DeliveryTask> items;

  /// Branch-to-branch transfer trips (kind=branch_transfer_trip)
  /// riding in the same list — never parsed as shipments.
  final List<BranchTransferTripTask> transferTrips;
  final Map<String, int> counts;
  final int currentPage;
  final int lastPage;
  final int total;

  /// True when this page is the on-device cache served offline
  /// (no live list): items include past tasks, so callers must
  /// not treat every item as currently assigned.
  final bool fromCache;

  bool get hasMore => currentPage < lastPage;
  int get pickupCount => counts['pickup'] ?? 0;
  int get deliveryCount => counts['delivery'] ?? 0;
}

/// A real weight is always > 0 (backend minimum 0.01 kg); null,
/// zero or negative values — including stale cached fabrications —
/// mean «لم يوزن بعد».
double? _positiveOrNull(Object? value) {
  final number = _asDouble(value);
  if (number == null || number <= 0) return null;
  return roundWeightKg(number);
}

/// First real (> 0) weight among [keys], decimal-string tolerant.
double? _firstPositive(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = _positiveOrNull(json[key]);
    if (value != null) return value;
  }
  return null;
}

String _groupThousands(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// First usable number among [keys] — a stored 0/0 point is the
/// old fabrication and never counts as a real location.
double? _firstDouble(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = _asDouble(json[key]);
    if (value != null && value != 0) return value;
  }
  return null;
}

/// Numbers may arrive as JSON numbers or numeric strings depending
/// on the backend cast — accept both, keep null as null.
double? _asDouble(Object? value) => parseBackendDouble(value);

int? _asRial(Object? value) => _asDouble(value)?.round();

/// A real shipment price is always > 0 once weighed; null, zero
/// or negative means «لم يحسب بعد», never a 0 price.
int? _positiveRial(Object? value) {
  final rial = _asRial(value);
  return rial == null || rial <= 0 ? null : rial;
}

int? _positiveCount(Object? value) {
  final count = parseBackendInt(value);
  return count == null || count <= 0 ? null : count;
}

int? _nonNegativeRial(Object? value) {
  final rial = _asRial(value);
  return rial == null || rial < 0 ? null : rial;
}
