/// A branch-to-branch transfer trip assigned to this courier
/// (kind=branch_transfer_trip, Ahmed 2026-12-28): one task carrying
/// one or many shipments from the pickup branch to the delivery
/// branch inside the same city. Custody is warehouse keeper ↔
/// courier at both ends: the source keeper hands over (status
/// in_progress, transfer code appears), the destination keeper
/// confirms with that code — the courier never completes it
/// himself, and no recipient phone/code ever rides here.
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
  });

  final int id;
  final String tripNumber;

  /// Raw backend trip status: scheduled | in_progress.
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

  bool get isInProgress => status == 'in_progress';
  int get shipmentCount => shipmentsCount ?? shipments.length;

  factory BranchTransferTripTask.fromJson(Map<String, dynamic> json) {
    String? branchField(String key, String field) {
      final branch = json[key];
      if (branch is Map) {
        final value = branch[field]?.toString().trim();
        return (value == null || value.isEmpty) ? null : value;
      }
      return null;
    }

    final rawShipments = json['shipments'];
    final code = json['transfer_code']?.toString().trim();
    return BranchTransferTripTask(
      id: (json['id'] as num?)?.toInt() ?? 0,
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
      shipmentsCount: (json['shipments_count'] as num?)?.toInt(),
      transferCode: (code == null || code.isEmpty) ? null : code,
    );
  }
}

class TransferTripShipment {
  const TransferTripShipment({
    required this.trackingNumber,
    this.recipientName,
    this.totalWeightKg,
    this.parcelsCount,
  });

  final String trackingNumber;
  final String? recipientName;
  final double? totalWeightKg;
  final int? parcelsCount;

  factory TransferTripShipment.fromJson(Map<String, dynamic> json) {
    final weight = (json['total_weight'] as num?)?.toDouble();
    return TransferTripShipment(
      trackingNumber: json['tracking_number']?.toString() ?? '',
      recipientName: json['recipient_name']?.toString(),
      totalWeightKg: (weight == null || weight <= 0) ? null : weight,
      parcelsCount: (json['parcels_count'] as num?)?.toInt(),
    );
  }
}
