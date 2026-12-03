import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/result.dart';
import '../entities/delivery_task.dart';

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

  /// Verify the sender's pickup code for a pickup task.
  Future<Result<PickupVerificationResult>> verifyPickup(int id, String code);

  /// Mark a delivery task as out for delivery.
  Future<Result<DeliveryTask>> startDelivery(int id);

  /// Confirm final delivery with the recipient's code.
  Future<Result<DeliveryTask>> verifyDelivery(int id, String code);
}
