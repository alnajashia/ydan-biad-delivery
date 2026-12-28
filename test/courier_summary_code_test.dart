import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/delivery_task.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/delivery_task_details_screen.dart';

import 'fixtures.dart';

/// Ahmed 2026-12-27: after pickup is confirmed (weight entered,
/// system price confirmed, sender code entered), reopening the
/// shipment must show the summary — details, current status and
/// the code he gives the branch employee — never the pickup
/// stages from the beginning again.
void main() {
  DeliveryTask collectedTask() {
    final json = weighedPickupTaskJson();
    json['branch_confirmation_code'] = '654321';
    return DeliveryTask.fromJson(json);
  }

  test('branch code parses and round-trips through the cache', () {
    final task = collectedTask();
    expect(task.branchConfirmationCode, '654321');
    expect(task.isCollectedPickup, isTrue);

    final restored = DeliveryTask.fromJson(task.toJson());
    expect(restored.branchConfirmationCode, '654321');
    expect(restored.status, task.status);
    expect(restored.totalWeightKg, task.totalWeightKg);
    expect(restored.totalPriceRial, task.totalPriceRial);
  });

  testWidgets('collected pickup reopens as summary with branch code', (
    tester,
  ) async {
    final task = collectedTask();
    final repo = FakeCourierRepository(tasks: [task]);
    await tester.pumpWidget(
      wrapScreen(DeliveryTaskDetailsScreen(task: task, repository: repo)),
    );
    await tester.pumpAndSettle();

    // Summary: status, weight/price and the branch code card.
    expect(find.textContaining('في طريقها إلى فرع الاستلام'), findsWidgets);
    expect(find.text('الرمز الذي تعطيه لموظف الفرع'), findsOneWidget);
    expect(find.text('654321'), findsOneWidget);
    expect(find.textContaining('6.80'), findsWidgets);

    // No restart of any pickup stage is reachable.
    expect(find.text('بدء مهمة الاستلام'), findsNothing);
    expect(find.text('التحقق من الطرود'), findsNothing);
  });

  testWidgets('awaiting pickup still offers the stages, no code card', (
    tester,
  ) async {
    final task = pickupTask();
    final repo = FakeCourierRepository(tasks: [task]);
    await tester.pumpWidget(
      wrapScreen(DeliveryTaskDetailsScreen(task: task, repository: repo)),
    );
    await tester.pumpAndSettle();

    expect(find.text('الرمز الذي تعطيه لموظف الفرع'), findsNothing);
    await tester.scrollUntilVisible(find.text('بدء مهمة الاستلام'), 200);
    expect(find.text('بدء مهمة الاستلام'), findsOneWidget);
    expect(find.text('التحقق من الطرود'), findsOneWidget);
  });
}
