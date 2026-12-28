import '../../../../core/utils/number_parsing.dart';
import 'delivery_task.dart';

/// The price breakdown the courier shows the sender, exactly as the
/// backend calculated it — the app never invents a number.
///
/// Pre-receipt model: the shipment price is calculated by the
/// backend ONLY after an actual weight is recorded (courier
/// verify-pickup with `actual_weight`, or branch receipt). Before
/// that [shipmentPriceRial] and [totalRial] stay null
/// («لم يُحسب بعد»). The route likewise has no sender branch until
/// branch receipt («لم تُسلَّم بعد»).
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
    this.pricePerKgRial,
    this.weightChargeRial,
    this.pickupFeeRial,
    this.pricingMode,
    this.flatChargeRial,
    this.homeDeliveryPrepaidFeeRial,
    this.homeDeliveryPrepaidBySender = false,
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

  /// Preview detail behind [shipmentPriceRial] when it came from
  /// the backend price-preview: per-kg rate, weight charge and
  /// home-pickup fee (weight charge + pickup fee = shipment price).
  final int? pricePerKgRial;
  final int? weightChargeRial;
  final int? pickupFeeRial;

  /// Backend pricing mode (`per_kg` | `flat_intra_city` |
  /// `default_per_kg`). Same-city flat pricing is a fixed amount
  /// for the whole shipment, NOT a per-kg weight charge, so the
  /// screen must label it «أجرة النقل داخل المدينة» — never
  /// «أجرة الوزن» (Ahmed's same-city model, 2026-12-27).
  final String? pricingMode;
  final int? flatChargeRial;

  /// Sender prepaid «رسوم التوصيل إلى المنزل»: recipient pays
  /// 0 («مدفوعة من المرسل»); else he pays [deliveryPriceRial].
  final bool homeDeliveryPrepaidBySender;

  /// Prepaid amount already included in [shipmentPriceRial] —
  /// shown in the fee row, never added again to the total.
  final int? homeDeliveryPrepaidFeeRial;

  bool get isFlatIntraCity => pricingMode == 'flat_intra_city';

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
  // A real backend price is never hidden just because this copy
  // carries no recorded weight (flat same-city price, or a
  // response that priced without echoing the weight), and the
  // entered weight never changes a backend-calculated total.
  final rawShipmentPrice = task.shipmentPriceRial ?? task.totalPriceRial;
  final shipmentPrice = rawShipmentPrice == null || rawShipmentPrice <= 0
      ? null
      : rawShipmentPrice;
  // A zero delivery fee is «لم يُطلب توصيل للمنزل بعد», never a
  // «0 ريال» row.
  final rawDeliveryPrice = task.deliveryFeeRial;
  final deliveryPrice = rawDeliveryPrice == null || rawDeliveryPrice <= 0
      ? null
      : rawDeliveryPrice;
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
    homeDeliveryPrepaidFeeRial: task.homeDeliveryPrepaidFeeRial,
    homeDeliveryPrepaidBySender: task.homeDeliveryPrepaidBySender,
  );
}

/// Builds the breakdown from a backend price-preview response
/// (`POST /courier/tasks/{id}/price-preview`): the courier weighed
/// the shipment and the backend priced that actual weight —
/// weight charge (route row, else default per-kg) + home-pickup
/// fee = shipment price; grand total adds the recipient
/// home-delivery price when one exists. Nothing is recorded yet;
/// verify-pickup stores exactly this shipment price. Returns
/// null when no positive shipment price came back — the screen
/// then says «لم يحسب بعد» instead of showing 0.
ShipmentPriceBreakdown? priceBreakdownFromPreview(
  DeliveryTask task,
  double totalWeightKg,
  Map<String, dynamic> price,
) {
  // Decimal-string tolerant («4500.00»): a real price component
  // never drops over its shape. Zero/negative components are
  // absent rows, never «0 ريال».
  int? rial(List<String> keys) {
    for (final key in keys) {
      final value = parseBackendInt(price[key]);
      if (value != null) return value;
    }
    return null;
  }

  int? positive(List<String> keys) {
    final value = rial(keys);
    return value == null || value <= 0 ? null : value;
  }

  final shipmentPrice = positive(const ['shipment_price', 'total_price']);
  if (shipmentPrice == null) return null;
  final deliveryPrice = positive(const [
    'home_delivery_fee',
    'delivery_fee',
    'delivery_price',
    'delivery_charge',
  ]);
  final pricingMode = price['pricing_mode']?.toString();
  final isFlat = pricingMode == 'flat_intra_city';
  return ShipmentPriceBreakdown(
    senderBranchName: task.senderBranchName,
    receiverBranchName: task.receiverBranchName,
    totalWeightKg: totalWeightKg,
    parcelCount: task.parcelCount,
    shipmentPriceRial: shipmentPrice,
    deliveryPriceRial: deliveryPrice,
    totalRial: shipmentPrice + (deliveryPrice ?? 0),
    // Flat intra-city pricing has NO per-kg rate, whatever a
    // stray field says — «سعر الكيلو» must not appear beside
    // «أجرة النقل داخل المدينة».
    pricePerKgRial: isFlat ? null : positive(const ['price_per_kg']),
    weightChargeRial: positive(const ['weight_charge']),
    pickupFeeRial: positive(const ['pickup_fee', 'home_pickup_fee']),
    pricingMode: pricingMode,
    flatChargeRial: positive(const ['flat_charge', 'flat_intra_city_charge']),
    homeDeliveryPrepaidFeeRial: positive(const ['home_delivery_prepaid_fee']),
    homeDeliveryPrepaidBySender:
        price['home_delivery_prepaid_by_sender'] == true ||
        price['sender_pays_home_delivery'] == true ||
        price['home_delivery_paid_by_sender'] == true ||
        task.homeDeliveryPrepaidBySender,
  );
}
