import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/result.dart';
import '../entities/delivery_task.dart';
import '../entities/shipment_price_breakdown.dart';

/// The courier task contract the presentation layer depends on.
abstract interface class CourierRepository {
  /// One page of my tasks (optionally filtered by kind / status).
  Future<Result<CourierTaskPage>> tasks({
    CourierTaskKind? kind,
    ShipmentStatus? status,
    int page = 1,
  });

  /// Full detail of one of my tasks (404 surfaces as a failure).
  Future<Result<DeliveryTask>> task(int id);

  /// System price for the weight the courier just weighed, shown
  /// to the sender BEFORE the pickup code. The backend prices the
  /// actual weight without recording it yet; verify-pickup then
  /// stores exactly this total. Never a fabricated 0 — a failure
  /// surfaces as a plain-Arabic pending message on the screen.
  Future<Result<ShipmentPriceBreakdown>> pricePreview(
    DeliveryTask task,
    double actualWeightKg, {
    List<ParcelWeightEntry>? parcelWeights,
  });

  /// Verify the sender's pickup code for a pickup task, sending
  /// the courier-weighed total [actualWeightKg] so the backend
  /// records it and calculates the price from it. Weighing never
  /// assigns a sender branch — that happens at branch receipt.
  Future<Result<PickupVerificationResult>> verifyPickup(
    int id,
    String code, {
    double? actualWeightKg,
    List<ParcelWeightEntry>? parcelWeights,
  });

  /// Mark a delivery task as out for delivery.
  Future<Result<DeliveryTask>> startDelivery(int id);

  /// Confirm final delivery with the recipient's code.
  Future<Result<DeliveryTask>> verifyDelivery(int id, String code);

  /// Puts my «لم تُنجز» / «قيد الإنجاز» task «معلقة» (`on_hold`)
  /// with an optional [reason].
  Future<Result<DeliveryTask>> holdTask(int id, {String? reason});

  /// Resumes my «معلقة» task to its previous status.
  Future<Result<DeliveryTask>> resumeTask(int id);

  /// Puts my «لم تُنجز» / «قيد الإنجاز» transfer trip «معلقة»
  /// with an optional [reason].
  Future<Result<BranchTransferTripTask>> holdTransferTrip(
    int id, {
    String? reason,
  });

  /// Resumes my «معلقة» transfer trip to its previous status.
  Future<Result<BranchTransferTripTask>> resumeTransferTrip(int id);
}
