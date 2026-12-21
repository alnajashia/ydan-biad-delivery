import 'delivery_task.dart';

/// The system-price breakdown the courier shows the sender.
///
/// Pre-receipt model: the price is calculated by the backend ONLY
/// after an actual weight is recorded (courier verify-pickup with
/// `actual_weight`, or branch receipt). Before that there is no
/// price to show — [shippingChargeRial] and [totalRial] stay null
/// («لم يحسب بعد») and nothing is invented client-side. The route
/// likewise has no sender branch until branch receipt
/// («لم تصل إلى فرع الإرسال بعد»).
class ShipmentPriceBreakdown {
  const ShipmentPriceBreakdown({
    required this.senderBranchName,
    required this.receiverBranchName,
    required this.totalWeightKg,
    required this.parcelCount,
    required this.shippingChargeRial,
    required this.deliveryFeeRial,
    required this.totalRial,
  });

  /// Null until the shipment is received at the sender branch.
  final String? senderBranchName;
  final String? receiverBranchName;

  /// The courier-entered total actual weight (kg) for this pickup.
  final double totalWeightKg;
  final int parcelCount;

  /// Route price + price_per_kg × weight (system total minus the
  /// home-delivery fee), or null while the backend has not
  /// calculated a price yet.
  final int? shippingChargeRial;

  /// Receiver-branch home-delivery fee (0 when none was charged).
  final int deliveryFeeRial;

  /// The system total the customer pays, or null while uncalculated.
  final int? totalRial;

  bool get hasDeliveryFee => deliveryFeeRial > 0;
  bool get isPriceCalculated => totalRial != null;
}

/// Builds the breakdown from the task's real API values and the
/// courier-entered total weight. A price is shown only when the
/// backend already calculated one from a recorded actual weight;
/// the entered weight alone never fabricates a total. When a price
/// exists, `total == shipping charge + delivery fee` holds exactly.
ShipmentPriceBreakdown calculatePriceBreakdown(
  DeliveryTask task,
  double totalWeightKg,
) {
  final total = task.totalWeightKg == null ? null : task.totalPriceRial;
  // No fee split is shown before the price itself exists.
  final deliveryFee = total == null ? 0 : (task.deliveryFeeRial ?? 0);
  return ShipmentPriceBreakdown(
    senderBranchName: task.senderBranchName,
    receiverBranchName: task.receiverBranchName,
    totalWeightKg: totalWeightKg,
    parcelCount: task.parcelCount,
    shippingChargeRial: total == null ? null : total - deliveryFee,
    deliveryFeeRial: deliveryFee,
    totalRial: total,
  );
}
