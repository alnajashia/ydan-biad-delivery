import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/delivery_task.dart';
import '../../domain/entities/shipment_price_breakdown.dart';
import '../../domain/repositories/courier_repository.dart';
import '../datasources/courier_remote_data_source.dart';

class CourierRepositoryImpl implements CourierRepository {
  const CourierRepositoryImpl(this._remote);

  final CourierRemoteDataSource _remote;

  @override
  Future<Result<CourierTaskPage>> tasks({
    CourierTaskKind? kind,
    ShipmentStatus? status,
    int page = 1,
  }) => _guard(() => _remote.tasks(kind: kind, status: status, page: page));

  @override
  Future<Result<DeliveryTask>> task(int id) => _guard(() => _remote.task(id));

  @override
  Future<Result<ShipmentPriceBreakdown>> pricePreview(
    DeliveryTask task,
    double actualWeightKg, {
    List<ParcelWeightEntry>? parcelWeights,
  }) => _guard(
    () => _remote.pricePreview(
      task,
      actualWeightKg,
      parcelWeights: parcelWeights,
    ),
  );

  @override
  Future<Result<PickupVerificationResult>> verifyPickup(
    int id,
    String code, {
    double? actualWeightKg,
    List<ParcelWeightEntry>? parcelWeights,
  }) => _guard(
    () => _remote.verifyPickup(
      id,
      code,
      actualWeightKg: actualWeightKg,
      parcelWeights: parcelWeights,
    ),
  );

  @override
  Future<Result<DeliveryTask>> startDelivery(int id) =>
      _guard(() => _remote.startDelivery(id));

  @override
  Future<Result<DeliveryTask>> verifyDelivery(int id, String code) =>
      _guard(() => _remote.verifyDelivery(id, code));

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }
}
