import 'delivery_task.dart';

/// The system-price breakdown the courier shows the sender, computed
/// from the backend's pricing formula.
///
/// `ShipmentPricingService` (backend): total = route price +
/// (price_per_kg × total weight) + receiver-branch delivery fee.
/// The courier API (`GET /courier/tasks…`) returns only the system
/// total (`total_price`) and the delivery fee (`delivery_fee`) —
/// the route price and the per-kg rate are not exposed to the
/// courier role (the prices reference is customer-role only, the
/// shipping-prices CRUD is admin-only) — so the route + weight
/// components cannot be split client-side without inventing numbers.
/// They are shown combined as [shippingChargeRial] =
/// total − delivery fee, which keeps the identity
/// total = shipping charge + delivery fee exact.
class ShipmentPriceBreakdown {
  const ShipmentPriceBreakdown({
    required this.routeLabel,
    required this.totalWeightKg,
    required this.parcelCount,
    required this.shippingChargeRial,
    required this.deliveryFeeRial,
    required this.totalRial,
  });

  /// «صنعاء - تعز» style route from the two branch names.
  final String routeLabel;
  final double totalWeightKg;
  final int parcelCount;

  /// Route price + price_per_kg × weight, as one honest number:
  /// the system total minus the delivery fee.
  final int shippingChargeRial;

  /// Receiver-branch home-delivery fee (0 when none was charged).
  final int deliveryFeeRial;

  /// The system total the customer pays.
  final int totalRial;

  bool get hasDeliveryFee => deliveryFeeRial > 0;
}

/// Builds the breakdown from a task's real API values and the
/// courier-entered total weight. The identity
/// `total == shipping charge + delivery fee` always holds.
ShipmentPriceBreakdown calculatePriceBreakdown(
  DeliveryTask task,
  double totalWeightKg,
) {
  final deliveryFee = task.deliveryFeeRial ?? 0;
  return ShipmentPriceBreakdown(
    routeLabel: task.routeLabel,
    totalWeightKg: totalWeightKg,
    parcelCount: task.parcelCount,
    shippingChargeRial: task.totalPriceRial - deliveryFee,
    deliveryFeeRial: deliveryFee,
    totalRial: task.totalPriceRial,
  );
}
