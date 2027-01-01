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
      // «معلقة» is its own state (Ahmed, 2026-12-29).
      expect(
        courierTaskStateFor(ShipmentStatus.onHold),
        CourierTaskState.onHold,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.onHold, inProgress: true),
        CourierTaskState.onHold,
      );
    });

    test('collected pickup is in progress until branch receipt', () {
      // In the courier's custody on the way to the branch: never
      // «منجزة», even with the old local completed flag set.
      expect(
        courierTaskStateFor(ShipmentStatus.toSourceBranch),
        CourierTaskState.inProgress,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.toSourceBranch, completed: true),
        CourierTaskState.inProgress,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.awaitingPickup, completed: true),
        CourierTaskState.notDone,
      );
      // Branch receipt confirmed: status moved on, or the task
      // left the courier's live list after custody.
      expect(
        courierTaskStateFor(ShipmentStatus.atSourceBranch),
        CourierTaskState.done,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.inTransit),
        CourierTaskState.done,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.toSourceBranch, leftLiveList: true),
        CourierTaskState.done,
      );
    });

    test('delivery is done only when delivered', () {
      expect(
        courierTaskStateFor(ShipmentStatus.outForDelivery),
        CourierTaskState.inProgress,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.outForDelivery, completed: true),
        CourierTaskState.inProgress,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.delivered),
        CourierTaskState.done,
      );
      expect(
        courierTaskStateFor(ShipmentStatus.cancelled),
        CourierTaskState.done,
      );
      // Local completion counts only once the task left the list.
      expect(
        courierTaskStateFor(
          ShipmentStatus.outForDelivery,
          completed: true,
          leftLiveList: true,
        ),
        CourierTaskState.done,
      );
    });

    test('current statuses are the ones the backend still lists', () {
      expect(isCurrentTaskStatus(ShipmentStatus.awaitingPickup), isTrue);
      expect(isCurrentTaskStatus(ShipmentStatus.atDestinationBranch), isTrue);
      expect(isCurrentTaskStatus(ShipmentStatus.outForDelivery), isTrue);
      expect(isCurrentTaskStatus(ShipmentStatus.toSourceBranch), isTrue);
      expect(isCurrentTaskStatus(ShipmentStatus.atSourceBranch), isFalse);
      // A held task stays current so its carrier can resume it.
      expect(isCurrentTaskStatus(ShipmentStatus.onHold), isTrue);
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

    test('delivery task: grand total = shipment + delivery price', () {
      // Backend: delivery_fee never changes total_price.
      final b = calculatePriceBreakdown(deliveryTask(), 1.2);
      expect(b.deliveryPriceRial, 500);
      expect(b.hasDeliveryPrice, isTrue);
      expect(b.shipmentPriceRial, 2000);
      expect(b.totalRial, 2500);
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
      // Still awaiting pickup on the server: the local flag alone
      // never makes a live task «منجزة».
      expect(store.stateOf(task), CourierTaskState.notDone);
    });

    test('custody heals the old completed flag; leaving the live '
        'list after custody is done', () async {
      final store = await testTaskStore();
      final custody = weighedPickupTask();
      // Older version marked it completed at pickup confirmation.
      await store.markCompleted(custody.id);
      await store.cacheTasks([custody]);
      expect(store.isCompleted(custody.id), isFalse);
      expect(store.isInProgress(custody.id), isTrue);
      expect(store.stateOf(custody), CourierTaskState.inProgress);

      // Still listed by the backend: in progress, counts as such.
      var merged = store.mergedWith([custody]);
      expect(
        merged.where((t) => store.stateOf(t) == CourierTaskState.done),
        isEmpty,
      );
      expect(store.stateOf(custody), CourierTaskState.inProgress);

      // Branch confirmed receipt: it leaves the live list, and
      // only then is the pickup leg done (home count included).
      merged = store.mergedWith(const []);
      expect(merged, hasLength(1));
      expect(store.stateOf(merged.single), CourierTaskState.done);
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
      final merged = reloaded.mergedWith([pickupTask(), deliveryTask()]);
      expect(merged.map((t) => t.id).toSet(), {12525, 12526});
      expect(merged, hasLength(2));

      // A pre-start task absent from a complete live list was
      // deleted/cancelled/reassigned (soft-delete model,
      // 2027-01-01): it leaves the merged list instead of
      // lingering as «لم تُنجز» from the cache.
      final afterDelete = reloaded.mergedWith([pickupTask()]);
      expect(afterDelete.map((t) => t.id), [12525]);
    });
  });
}
