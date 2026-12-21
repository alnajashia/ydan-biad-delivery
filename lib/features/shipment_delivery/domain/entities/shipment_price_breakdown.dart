import 'delivery_task.dart';

/// The price breakdown the courier shows the sender, exactly as the
/// backend calculated it — the app never invents a number.
///
/// Pre-receipt model: the shipment price is calculated by the
/// backend ONLY after an actual weight is recorded (courier
/// verify-pickup with `actual_weight`, or branch receipt). Before
/// that [shipmentPriceRial] and [totalRial] stay null
/// («لم يُحسب بعد»). The route likewise has no sender branch until
/// branch receipt («لم تصل إلى فرع الإرسال بعد»).
///
/// Backend pricing: `total_price` is the shipment price
/// (price-per-kg × actual weight + home-pickup fee).
/// `delivery_fee` is the separate home-delivery-to-recipient fee,
/// recorded later at the destination branch; it never changes
/// `total_price`, so the grand total is shipment price + delivery
/// price.
class ShipmentPriceBreakdown {
  const ShipmentPriceBreakdown({
    required this.senderBranchName,
    required this.receiverBranchName,
    required this.totalWeightKg,
    required this.parcelCount,
    required this.shipmentPriceRial,
    required this.deliveryPriceRial,
    required this.totalRial,
  });

  /// Null until the shipment is received at the sender branch.
  final String? senderBranchName;
  final String? receiverBranchName;

  /// The courier-entered total actual weight (kg) for this pickup.
  final double totalWeightKg;
  final int parcelCount;

  /// سعر الشحنة — null until the backend calculates it from the
  /// actual weight.
  final int? shipmentPriceRial;

  /// سعر التوصيل للمنزل — null until home delivery is requested
  /// and priced by the backend.
  final int? deliveryPriceRial;

  /// الإجمالي = shipment price + delivery price; null while the
  /// shipment price itself is still pending.
  final int? totalRial;

  bool get isPriced => shipmentPriceRial != null;
  bool get isPriceCalculated => isPriced;
  bool get hasDeliveryPrice => deliveryPriceRial != null;

  // Compatibility aliases for the pre-receipt naming.
  int? get shippingChargeRial => shipmentPriceRial;
  int get deliveryFeeRial => deliveryPriceRial ?? 0;
  bool get hasDeliveryFee => hasDeliveryPrice;
}

/// Builds the breakdown from the task's real API values and the
/// courier-entered total weight. A price is shown only when the
/// backend already calculated one from a recorded actual weight;
/// the entered weight alone never fabricates a total, and nulls
/// stay null (pending), never 0.
ShipmentPriceBreakdown calculatePriceBreakdown(
  DeliveryTask task,
  double totalWeightKg,
) {
  final shipmentPrice = task.totalWeightKg == null
      ? null
      : (task.shipmentPriceRial ?? task.totalPriceRial);
  final deliveryPrice = task.deliveryFeeRial;
  return ShipmentPriceBreakdown(
    senderBranchName: task.senderBranchName,
    receiverBranchName: task.receiverBranchName,
    totalWeightKg: totalWeightKg,
    parcelCount: task.parcelCount,
    shipmentPriceRial: shipmentPrice,
    deliveryPriceRial: deliveryPrice,
    totalRial: shipmentPrice == null
        ? null
        : shipmentPrice + (deliveryPrice ?? 0),
  );
}
