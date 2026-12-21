import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_delivery/core/constants/app_enums.dart';
import 'package:ydan_biad_delivery/core/storage/cache_helper.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/data/datasources/courier_task_store.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/shipment_price_breakdown.dart';

import 'fixtures.dart';

Future<CourierTaskStore> _storeOver(SharedPreferences prefs) async {
  final store = CourierTaskStore(CacheHelper(prefs));
  await store.load();
  return store;
}

void main() {
  group('CourierTaskState mapping (owner’s words)', () {
    test('awaiting pickup is not done; started is in progress', () {
      expect(
        courierTaskStateFor(ShipmentStatus.awaitingPickup),
        CourierTaskState.notDone,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.awaitingPickup, inProgress: true),
        CourierTaskState.inProgress,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.atDestinationBranch),
        CourierTaskState.notDone,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.onHold),
        CourierTaskState.notDone,
      );
    });

    test('collected / delivered / cancelled is done', () {
      expect(
        courierTaskStateFor(ShipmentStatus.toSourceBranch),
        CourierTaskState.done,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.delivered),
        CourierTaskState.done,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.cancelled),
        CourierTaskState.done,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.awaitingPickup, completed: true),
        CourierTaskState.done,
      );
    });

    test('current statuses are the ones the backend still lists', () {
      expect(isCurrentTaskStatus(ShipmentStatus.awaitingPickup), isTrue);
      expect(isCurrentTaskStatus(ShipmentStatus.atDestinationBranch), isTrue);
      expect(isCurrentTaskStatus(ShipmentStatus.outForDelivery), isTrue);
      expect(isCurrentTaskStatus(ShipmentStatus.toSourceBranch), isFalse);
      expect(isCurrentTaskStatus(ShipmentStatus.atSourceBranch), isFalse);
      expect(isCurrentTaskStatus(ShipmentStatus.onHold), isFalse);
      expect(isCurrentTaskStatus(ShipmentStatus.delivered), isFalse);
    });
  });

  group('ShipmentPriceBreakdown (ShipmentPricingService formula)', () {
    test('pre-receipt pickup: no sender branch and no price yet', () {
      final b = calculatePriceBreakdown(pickupTask(), 6.8);
      expect(b.senderBranchName, isNull);
      expect(b.receiverBranchName, 'تعز');
      expect(b.totalWeightKg, 6.8);
      expect(b.parcelCount, 3);
      expect(b.deliveryFeeRial, 0);
      expect(b.hasDeliveryFee, isFalse);
      // Entered weight alone never fabricates a price.
      expect(b.shippingChargeRial, isNull);
      expect(b.totalRial, isNull);
      expect(b.isPriceCalculated, isFalse);
    });

    test('weighed pickup: total is all shipping charge, no delivery fee', () {
      final b = calculatePriceBreakdown(weighedPickupTask(), 6.8);
      expect(b.senderBranchName, isNull);
      expect(b.shippingChargeRial, 4500);
      expect(b.totalRial, 4500);
      expect(b.isPriceCalculated, isTrue);
      expect(b.shippingChargeRial! + b.deliveryFeeRial, b.totalRial);
    });

    test('delivery task: total = shipping charge + delivery fee', () {
      final b = calculatePriceBreakdown(deliveryTask(), 1.2);
      expect(b.deliveryFeeRial, 500);
      expect(b.hasDeliveryFee, isTrue);
      expect(b.shippingChargeRial, 1500);
      expect(b.totalRial, 2000);
      expect(b.shippingChargeRial! + b.deliveryFeeRial, b.totalRial);
    });

    test('entered weight never changes the backend system total', () {
      final b = calculatePriceBreakdown(weighedPickupTask(), 99.5);
      expect(b.totalRial, 4500);
      expect(b.shippingChargeRial, 4500);
    });
  });

  group('CourierTaskStore (SharedPreferences)', () {
    test('favorite toggle persists across store instances', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      final first = await _storeOver(prefs);
      await first.toggleFavorite(12525);
      expect(first.isFavorite(12525), isTrue);

      final second = await _storeOver(prefs);
      expect(second.isFavorite(12525), isTrue);

      await second.toggleFavorite(12525);
      expect(second.isFavorite(12525), isFalse);
      final third = await _storeOver(prefs);
      expect(third.isFavorite(12525), isFalse);
    });

    test('in-progress then completed moves the task state', () async {
      final store = await testTaskStore();
      final task = pickupTask();
      expect(store.stateOf(task), CourierTaskState.notDone);

      await store.markInProgress(task.id);
      expect(store.isInProgress(task.id), isTrue);
      expect(store.stateOf(task), CourierTaskState.inProgress);

      await store.markCompleted(task.id);
      expect(store.isInProgress(task.id), isFalse);
      expect(store.isCompleted(task.id), isTrue);
      expect(store.stateOf(task), CourierTaskState.done);
    });

    test('cached tasks round-trip and merge without duplicates', () async {
      final store = await testTaskStore();
      await store.cacheTasks([pickupTask(), deliveryTask()]);

      final reloaded = CourierTaskStore(
        CacheHelper(await SharedPreferences.getInstance()),
      );
      await reloaded.load();
      expect(reloaded.cachedTasks, hasLength(2));
      final cached = reloaded.cachedTasks.firstWhere((t) => t.id == 12525);
      expect(cached.recipientName, 'محمد الحداد');
      expect(cached.parcels, hasLength(3));
      // Cached pre-receipt task keeps its nulls (no fabricated
      // branch/weight/price after a round-trip).
      expect(cached.senderBranchName, isNull);
      expect(cached.totalWeightKg, isNull);
      expect(cached.totalPriceRial, isNull);
      expect(cached.hasCoordinates, isTrue);

      // Merging live tasks keeps each id once.
      final merged = reloaded.mergedWith([pickupTask()]);
      expect(merged.map((t) => t.id).toSet(), {12525, 12526});
      expect(merged, hasLength(2));
    });
  });
}
