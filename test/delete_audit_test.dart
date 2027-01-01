import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_delivery/core/storage/cache_helper.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/data/datasources/courier_task_store.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/delivery_task.dart';

import 'fixtures.dart';

/// Approved deletion model (2027-01-01): shipments/trips are
/// soft-deleted on the server. A pre-start task that vanishes from
/// a complete live list (deleted/cancelled/reassigned) must leave
/// the courier's lists/counts/search instead of lingering as
/// «لم تُنجز» from the on-device cache; custody/history tasks stay.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<CourierTaskStore> store() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = CourierTaskStore(CacheHelper(prefs));
    await s.load();
    return s;
  }

  DeliveryTask taskWith(int id, String status) => DeliveryTask.fromJson({
    ...pickupTaskJson(),
    'id': id,
    'tracking_number': 'YB-$id',
    'status': status,
  });

  test('deleted pre-start pickup leaves the merged list and cache', () async {
    final s = await store();
    final pickup = taskWith(1, 'awaiting_pickup');
    final custody = taskWith(2, 'to_source_branch');
    final delivered = taskWith(3, 'delivered');
    await s.cacheTasks([pickup, custody, delivered]);
    await s.toggleFavorite(1);

    // Complete live list no longer carries any of them.
    final merged = s.mergedWith(const []);
    expect(merged.map((t) => t.id), unorderedEquals([2, 3]));
    expect(s.cachedTasks.map((t) => t.id), unorderedEquals([2, 3]));
    expect(s.isFavorite(1), isFalse);
  });

  test('incomplete live page proves nothing: pre-start task stays', () async {
    final s = await store();
    await s.cacheTasks([taskWith(1, 'awaiting_pickup')]);
    final merged = s.mergedWith(const [], liveIsComplete: false);
    expect(merged.map((t) => t.id), [1]);
  });

  test('deleted at-destination delivery task leaves the list', () async {
    final s = await store();
    await s.cacheTasks([taskWith(4, 'at_destination_branch')]);
    expect(s.mergedWith(const []), isEmpty);
  });
}
