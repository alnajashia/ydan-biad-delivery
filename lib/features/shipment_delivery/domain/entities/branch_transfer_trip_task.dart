import '../../../../core/reference/reference_data.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/number_parsing.dart';
import 'delivery_task.dart';

/// A branch-to-branch transfer trip assigned to this courier
/// (kind=branch_transfer_trip, Ahmed 2026-12-28): one task carrying
/// one or many shipments from the pickup branch to the delivery
/// branch inside the same city. Custody is warehouse keeper ↔
/// courier at both ends: the source keeper hands over (status
/// in_progress, transfer code appears), the destination keeper
/// confirms with that code — the courier never completes it
/// himself, and no recipient phone/code ever rides here.
///
/// Weight truth (weight audit, 2026-12-28): the trip total is real
/// only once EVERY shipment is weighed. While any shipment is
/// unweighed the total stays unknown («لم يوزن بعد») and only the
/// known partial sum is shown, labelled as partial — never a
/// silent omission and never a partial sum dressed as the total.
class BranchTransferTripTask {
  const BranchTransferTripTask({
    required this.id,
    required this.tripNumber,
    required this.status,
    required this.sourceBranchName,
    required this.destinationBranchName,
    this.sourceBranchAddress,
    this.destinationBranchAddress,
    this.destinationBranchPhone,
    required this.shipments,
    this.shipmentsCount,
    this.transferCode,
    this.backendTotalWeightKg,
    this.backendKnownWeightKg,
    this.weighedShipmentsCount,
    this.unweighedShipmentsCount,
    this.updatedAt,
    this.previousStatus,
    this.heldAt,
    this.holdReason,
  });

  final int id;
  final String tripNumber;

  /// Raw backend trip status: scheduled | in_progress | on_hold
  /// | completed | cancelled. A trip that left the courier's
  /// live list while in his custody is kept locally as
  /// completed (history) — a held trip never is.
  final String status;
  final String sourceBranchName;
  final String destinationBranchName;
  final String? sourceBranchAddress;
  final String? destinationBranchAddress;
  final String? destinationBranchPhone;
  final List<TransferTripShipment> shipments;
  final int? shipmentsCount;

  /// Present only after the source keeper's handover, only for the
  /// assigned courier; he gives it to the destination keeper.
  final String? transferCode;

  /// Trip totals exactly as the backend computed them
  /// (`total_weight` null while any shipment is unweighed,
  /// `known_weight` the partial sum). Null when the response did
  /// not carry them — then they are derived from [shipments].
  final double? backendTotalWeightKg;
  final double? backendKnownWeightKg;
  final int? weighedShipmentsCount;
  final int? unweighedShipmentsCount;
  final DateTime? updatedAt;

  /// Hold record while «معلقة» (`on_hold`): the raw status it
  /// returns to on resume, when held, optional reason.
  final String? previousStatus;
  final DateTime? heldAt;
  final String? holdReason;

  /// Trip number for display — never the database id.
  String get displayTripNumber => tripNumber.trim().isNotEmpty
      ? tripNumber.trim()
      : 'رمز الرحلة غير متوفر بعد';

  bool get isScheduled => status == 'scheduled';
  bool get isInProgress => status == 'in_progress';
  bool get isOnHold => status == 'on_hold';
  bool get isDone => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get isActive => !isDone && !isCancelled;

  /// «تعليق» only while «لم تُنجز» / «قيد الإنجاز»; «استئناف»
  /// only while «معلقة».
  bool get canHold => isScheduled || isInProgress;
  bool get canResume => isOnHold;

  /// The owner's state label for this trip: the reference
  /// payload's task label when cached, else the built-in words
  /// (لم تُنجز / قيد الإنجاز / منجزة / ملغاة / معلقة).
  String get statusLabel =>
      ReferenceLabels.task(status) ??
      (isDone
          ? 'منجزة'
          : isCancelled
          ? 'ملغاة'
          : isOnHold
          ? 'معلقة'
          : isInProgress
          ? 'قيد الإنجاز'
          : 'لم تُنجز');
  int get shipmentCount => shipmentsCount ?? shipments.length;

  /// Shipments whose weight is still unknown, from the backend
  /// count when sent, else counted from the loaded shipments.
  int get unweighedCount =>
      unweighedShipmentsCount ??
      shipments.where((s) => s.totalWeightKg == null).length;

  /// The real trip total (kg): the backend total, else the sum of
  /// the shipment weights — but ONLY when every shipment is
  /// weighed. Null («لم يوزن بعد») while any is unweighed or the
  /// shipments themselves were not loaded.
  double? get totalWeightKg {
    final backend = backendTotalWeightKg;
    if (backend != null) return backend;
    if (shipments.isEmpty) {
      // An honestly empty trip weighs 0; a trip whose shipments
      // were not loaded has an unknown total.
      return shipmentCount == 0 ? 0 : null;
    }
    if (shipments.length < shipmentCount) return null;
    if (shipments.any((s) => s.totalWeightKg == null)) return null;
    return roundWeightKg(
      shipments.fold(0.0, (sum, s) => sum + s.totalWeightKg!),
    );
  }

  /// Sum of the weights known so far (kg) — shown only as a
  /// labelled partial while [totalWeightKg] is still unknown.
  double? get knownWeightKg {
    final backend = backendKnownWeightKg;
    if (backend != null) return backend;
    final known = shipments.where((s) => s.totalWeightKg != null);
    if (known.isEmpty) return null;
    return roundWeightKg(known.fold(0.0, (sum, s) => sum + s.totalWeightKg!));
  }

  /// Total parcels across the trip's shipments, or null when any
  /// shipment's parcel count is unknown (never a partial sum
  /// dressed as the total).
  int? get totalParcelsCount {
    if (shipments.isEmpty) return shipmentCount == 0 ? 0 : null;
    if (shipments.length < shipmentCount) return null;
    var sum = 0;
    for (final s in shipments) {
      final count = s.parcelsCount;
      if (count == null) return null;
      sum += count;
    }
    return sum;
  }

  /// «3.50 كجم», or «لم يوزن بعد» — with the labelled partial sum
  /// when some shipments are already weighed. Never silent.
  String get totalWeightLabel {
    final total = totalWeightKg;
    if (total != null) return '${total.toStringAsFixed(2)} كجم';
    final known = knownWeightKg;
    if (known != null && known > 0) {
      return 'لم يوزن بعد (المعروف حتى الآن ${known.toStringAsFixed(2)} كجم)';
    }
    return 'لم يوزن بعد';
  }

  String get totalParcelsLabel {
    final count = totalParcelsCount;
    return count == null
        ? 'عدد الطرود غير متوفر بعد'
        : Formatters.parcels(count);
  }

  /// This trip in a later local state (history): the destination
  /// keeper confirmed, so the code is spent and never shown again.
  BranchTransferTripTask asCompleted() => BranchTransferTripTask(
    id: id,
    tripNumber: tripNumber,
    status: 'completed',
    sourceBranchName: sourceBranchName,
    destinationBranchName: destinationBranchName,
    sourceBranchAddress: sourceBranchAddress,
    destinationBranchAddress: destinationBranchAddress,
    destinationBranchPhone: destinationBranchPhone,
    shipments: shipments,
    shipmentsCount: shipmentsCount,
    backendTotalWeightKg: backendTotalWeightKg,
    backendKnownWeightKg: backendKnownWeightKg,
    weighedShipmentsCount: weighedShipmentsCount,
    unweighedShipmentsCount: unweighedShipmentsCount,
    updatedAt: updatedAt,
  );

  /// Whether this copy is a later state of the same trip than
  /// [other]: a further-along status, a newer backend timestamp,
  /// or weight/code knowledge the other copy lacks. Guards the
  /// local cache against a stale list response landing late.
  bool isNewerThan(BranchTransferTripTask other) {
    if (other.id != id) return false;
    // Hold/resume moves sideways: timestamps decide.
    if (isOnHold != other.isOnHold) {
      final mineAt = heldAt ?? updatedAt;
      final theirsAt = other.heldAt ?? other.updatedAt;
      if (mineAt != null && theirsAt != null && mineAt != theirsAt) {
        return mineAt.isAfter(theirsAt);
      }
      if (isOnHold && heldAt != null && theirsAt == null) return true;
    }
    final mine = _statusRank(status);
    final theirs = _statusRank(other.status);
    if (mine != theirs) return mine > theirs;
    final a = updatedAt;
    final b = other.updatedAt;
    if (a != null && b != null && a != b) return a.isAfter(b);
    if (transferCode != null && other.transferCode == null) return true;
    if (totalWeightKg != null && other.totalWeightKg == null) return true;
    return false;
  }

  static int _statusRank(String status) => switch (status) {
    'scheduled' => 0,
    'on_hold' => 1,
    'in_progress' => 1,
    'completed' => 2,
    'cancelled' => 2,
    _ => 0,
  };

  /// Round-trip for the on-device trip cache (history): past trips
  /// leave the backend's live list, so the last-seen copy is kept
  /// locally exactly like past shipment tasks.
  Map<String, dynamic> toJson() => {
    'id': id,
    'trip_number': tripNumber,
    'kind': 'branch_transfer_trip',
    'status': status,
    'source_branch': {
      'name': sourceBranchName,
      'address_details': sourceBranchAddress,
    },
    'destination_branch': {
      'name': destinationBranchName,
      'address_details': destinationBranchAddress,
      'phone': destinationBranchPhone,
    },
    'shipments_count': shipmentsCount ?? shipments.length,
    'total_weight': backendTotalWeightKg,
    'known_weight': backendKnownWeightKg,
    'weighed_shipments_count': weighedShipmentsCount,
    'unweighed_shipments_count': unweighedShipmentsCount,
    'shipments': [for (final s in shipments) s.toJson()],
    'transfer_code': transferCode,
    'updated_at': updatedAt?.toIso8601String(),
    'previous_status': previousStatus,
    'held_at': heldAt?.toIso8601String(),
    'hold_reason': holdReason,
  };

  factory BranchTransferTripTask.fromJson(Map<String, dynamic> json) {
    String? branchField(String key, String field) {
      final branch = json[key];
      if (branch is Map) {
        final value = branch[field]?.toString().trim();
        return (value == null || value.isEmpty) ? null : value;
      }
      return null;
    }

    double? weightField(List<String> keys) {
      for (final key in keys) {
        final value = parseBackendDouble(json[key]);
        if (value != null && value >= 0) return roundWeightKg(value);
      }
      return null;
    }

    final rawShipments = json['shipments'];
    final code = json['transfer_code']?.toString().trim();
    return BranchTransferTripTask(
      id: parseBackendInt(json['id'] ?? json['trip_id']) ?? 0,
      tripNumber: json['trip_number']?.toString() ?? '',
      status: json['status']?.toString() ?? 'scheduled',
      sourceBranchName:
          branchField('source_branch', 'name') ??
          branchField('sender_branch', 'name') ??
          '',
      destinationBranchName:
          branchField('destination_branch', 'name') ??
          branchField('receiver_branch', 'name') ??
          '',
      sourceBranchAddress:
          branchField('source_branch', 'address_details') ??
          branchField('source_branch', 'address'),
      destinationBranchAddress:
          branchField('destination_branch', 'address_details') ??
          branchField('destination_branch', 'address'),
      destinationBranchPhone: branchField('destination_branch', 'phone'),
      shipments: rawShipments is List
          ? rawShipments
                .whereType<Map>()
                .map(
                  (e) => TransferTripShipment.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      shipmentsCount: parseBackendInt(
        json['shipments_count'] ?? json['shipment_count'],
      ),
      transferCode: (code == null || code.isEmpty) ? null : code,
      // Decimal-string totals («3.50») parse like numbers; a trip
      // total of exactly 0 is the honest empty-trip weight.
      backendTotalWeightKg: weightField(const [
        'total_weight',
        'total_weight_kg',
        'weight',
      ]),
      backendKnownWeightKg: weightField(const ['known_weight']),
      weighedShipmentsCount: parseBackendInt(json['weighed_shipments_count']),
      unweighedShipmentsCount: parseBackendInt(
        json['unweighed_shipments_count'],
      ),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      previousStatus: () {
        final v = json['previous_status']?.toString().trim();
        return (v == null || v.isEmpty) ? null : v;
      }(),
      heldAt: DateTime.tryParse(json['held_at']?.toString() ?? ''),
      holdReason: () {
        final v = json['hold_reason']?.toString().trim();
        return (v == null || v.isEmpty) ? null : v;
      }(),
    );
  }
}

class TransferTripShipment {
  const TransferTripShipment({
    required this.trackingNumber,
    this.recipientName,
    this.totalWeightKg,
    this.parcelsCount,
    this.parcels = const [],
  });

  final String trackingNumber;
  final String? recipientName;

  /// Real shipment weight (kg), or null while unweighed
  /// («لم يوزن بعد») — never a fabricated 0.
  final double? totalWeightKg;
  final int? parcelsCount;

  /// Parcel rows embedded by the backend (type / item count /
  /// weight) for the shipment dropdown (Ahmed, 2027-01-01).
  final List<DeliveryParcel> parcels;

  /// «2.50 كجم», or «لم يوزن بعد» — never silently omitted.
  String get weightLabel {
    final weight = totalWeightKg;
    if (weight == null) return 'لم يوزن بعد';
    return '${weight.toStringAsFixed(2)} كجم';
  }

  String get parcelsLabel => parcelsCount == null
      ? 'عدد الطرود غير متوفر بعد'
      : Formatters.parcels(parcelsCount!);

  Map<String, dynamic> toJson() => {
    'tracking_number': trackingNumber,
    'recipient_name': recipientName,
    'total_weight': totalWeightKg,
    'parcels_count': parcelsCount,
    'parcels': parcels.map((e) => e.toJson()).toList(),
  };

  factory TransferTripShipment.fromJson(Map<String, dynamic> json) {
    // Multi-key, decimal-string tolerant weight; when the shipment
    // total is absent but every parcel carries a real weight, the
    // parcel sum IS the shipment weight.
    double? weight;
    for (final key in const [
      'total_weight',
      'actual_weight',
      'total_weight_kg',
      'weight',
      'shipment_weight',
    ]) {
      final value = parseBackendDouble(json[key]);
      if (value != null && value > 0) {
        weight = roundWeightKg(value);
        break;
      }
    }
    final rawParcels = json['parcels'];
    final parcels = rawParcels is List
        ? rawParcels.whereType<Map>().toList()
        : const <Map>[];
    if (weight == null && parcels.isNotEmpty) {
      var sum = 0.0;
      var allWeighed = true;
      for (final parcel in parcels) {
        double? parcelWeight;
        for (final key in const [
          'weight',
          'weight_kg',
          'actual_weight',
          'parcel_weight',
        ]) {
          final value = parseBackendDouble(parcel[key]);
          if (value != null && value > 0) {
            parcelWeight = value;
            break;
          }
        }
        if (parcelWeight == null) {
          allWeighed = false;
          break;
        }
        sum += parcelWeight;
      }
      if (allWeighed) weight = roundWeightKg(sum);
    }
    return TransferTripShipment(
      trackingNumber: json['tracking_number']?.toString() ?? '',
      recipientName: json['recipient_name']?.toString(),
      totalWeightKg: weight,
      parcelsCount:
          _positiveCount(
            json['parcels_count'] ??
                json['parcel_count'] ??
                json['parcelsCount'],
          ) ??
          (parcels.isNotEmpty ? parcels.length : null),
      parcels: parcels
          .map((e) => DeliveryParcel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

int? _positiveCount(Object? value) {
  final count = parseBackendInt(value);
  return count == null || count <= 0 ? null : count;
}
