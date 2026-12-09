import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/shipment_delivery.dart';

import 'fixtures.dart';

void main() {
  test('pickup task parses from real backend JSON (#12525)', () {
    final task = pickupTask();
    expect(task.id, 12525);
    expect(task.isPickup, isTrue);
    expect(task.pickupPerson, 'عبدالله جعفر');
    expect(task.parcels, hasLength(3));
    expect(task.totalFeeRial, 4500);
    expect(task.routeLabel, 'صنعاء - تعز');
    expect(task.hasCoordinates, isTrue);
    expect(
      task.parcels.fold<double>(0, (s, p) => s + p.initialWeightKg),
      closeTo(6.8, 0.001),
    );
  });

  test('delivery task reads the home-delivery address snapshot', () {
    final task = deliveryTask();
    expect(task.isPickup, isFalse);
    expect(task.addressCity, 'تعز - الحوبان');
    expect(task.addressDetails, 'جوار الجامعة الوطنية');
    expect(task.deliveryFeeRial, 500);
    expect(task.hasCoordinates, isTrue);
  });

  testWidgets('verification gates the confirm button until all checked', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapScreen(
        ParcelVerificationScreen(task: pickupTask(), initiallyVerified: {}),
      ),
    );
    expect(find.text('تم التحقق من 0 من 3'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.check).at(i));
      await tester.pump();
    }
    expect(find.text('تم التحقق من 3 من 3'), findsOneWidget);
  });

  testWidgets('weights screen totals the initial weights to 6.80 kg', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapScreen(ParcelWeightsScreen(task: pickupTask())),
    );
    // The summary card sits below the fold in the test viewport; the
    // ListView builds it lazily, so scroll it into view first.
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pump();
    expect(find.text('6.80 كجم'), findsOneWidget);
  });

  testWidgets('price screen shows the 4,500 rial system total', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapScreen(SystemPriceScreen(task: pickupTask(), totalWeightKg: 6.8)),
    );
    expect(find.text('سعر الشحن (المسار + الوزن)'), findsOneWidget);
    // No delivery fee on this task, so the shipping charge and the
    // system total are the same number.
    expect(find.text('4,500 ريال'), findsNWidgets(2));
    expect(find.text('سيظهر هذا السعر للعميل على التطبيق'), findsOneWidget);
  });

  testWidgets('price screen splits delivery fee out of the total', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapScreen(SystemPriceScreen(task: deliveryTask(), totalWeightKg: 1.2)),
    );
    expect(find.text('1,500 ريال'), findsOneWidget);
    expect(find.text('500 ريال'), findsOneWidget);
    expect(find.text('2,000 ريال'), findsOneWidget);
  });
}
