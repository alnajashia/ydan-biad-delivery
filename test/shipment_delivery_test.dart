import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/errors/failure.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/shipment_delivery.dart';

import 'fixtures.dart';

void main() {
  test('pickup task parses from real backend JSON (#12525)', () {
    final task = pickupTask();
    expect(task.id, 12525);
    expect(task.isPickup, isTrue);
    expect(task.pickupPerson, 'عبدالله جعفر');
    expect(task.parcels, hasLength(3));
    // Pre-receipt: no sender branch, no weight, no price.
    expect(task.senderBranchName, isNull);
    expect(task.totalWeightKg, isNull);
    expect(task.totalPriceRial, isNull);
    expect(task.totalFeeRial, isNull);
    expect(task.parcels.every((p) => p.weightKg == null), isTrue);
    expect(task.hasCoordinates, isTrue);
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

  testWidgets('weights screen starts empty («لم يوزن بعد»), button grey '
      'until real weights are entered, then totals them', (tester) async {
    await tester.pumpWidget(
      wrapScreen(ParcelWeightsScreen(task: pickupTask())),
    );
    // No fabricated prefill: fields are empty with the pending hint.
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(3));
    for (var i = 0; i < 3; i++) {
      expect(tester.widget<TextField>(fields.at(i)).controller!.text, '');
    }
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pump();
    expect(find.text('لم يوزن بعد'), findsWidgets);
    expect(find.text('6.80 كجم'), findsNothing);
    // Grey/disabled until every parcel is weighed.
    final button = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('تم ادخال الاوزان'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(button.onPressed, isNull);

    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pump();
    await tester.enterText(fields.at(0), '2.5');
    await tester.enterText(fields.at(1), '1.8');
    await tester.enterText(fields.at(2), '2.5');
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pump();
    expect(find.text('6.80 كجم'), findsOneWidget);
  });

  testWidgets('weights screen rejects a zero weight in plain Arabic', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapScreen(ParcelWeightsScreen(task: pickupTask())),
    );
    await tester.enterText(find.byType(TextField).first, '0');
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pump();
    expect(
      find.text('أدخل وزنًا صحيحًا أكبر من صفر لكل طرد، مثال: 2.5'),
      findsOneWidget,
    );
  });

  testWidgets('price screen before confirmation shows «لم يحسب بعد» and '
      '«لم تُسلَّم بعد», never a fabricated total', (tester) async {
    await tester.pumpWidget(
      wrapScreen(SystemPriceScreen(task: pickupTask(), totalWeightKg: 6.8)),
    );
    expect(find.text('سعر الشحنة'), findsOneWidget);
    expect(find.text('رسوم التوصيل إلى المنزل'), findsOneWidget);
    expect(find.text('لم يحسب بعد'), findsNWidgets(2));
    expect(find.text('لم تُسلَّم بعد'), findsOneWidget);
    expect(find.text('4,500 ريال'), findsNothing);
    expect(find.text('0 ريال'), findsNothing);
  });

  testWidgets('price screen shows the real 4,500 total once the backend '
      'calculated it from the actual weight', (tester) async {
    await tester.pumpWidget(
      wrapScreen(
        SystemPriceScreen(task: weighedPickupTask(), totalWeightKg: 6.8),
      ),
    );
    // No delivery fee on this task, so the shipping charge and the
    // system total are the same number.
    expect(find.text('4,500 ريال'), findsNWidgets(2));
    expect(find.text('سيظهر هذا السعر للعميل على التطبيق'), findsNothing);
    // Weighing still did not assign a sender branch.
    expect(find.text('لم تُسلَّم بعد'), findsOneWidget);
  });

  testWidgets('price screen: shipment + delivery = grand total', (
    tester,
  ) async {
    // Backend: delivery_fee never changes total_price.
    await tester.pumpWidget(
      wrapScreen(SystemPriceScreen(task: deliveryTask(), totalWeightKg: 1.2)),
    );
    expect(find.text('سعر الشحنة'), findsOneWidget);
    expect(find.text('رسوم التوصيل إلى المنزل'), findsOneWidget);
    expect(find.text('2,000 ريال'), findsOneWidget);
    expect(find.text('500 ريال — يدفعها المستلم عند الاستلام'), findsOneWidget);
    expect(find.text('2,500 ريال'), findsOneWidget);
  });

  testWidgets('price screen after weighing shows the backend preview '
      '(shipment + delivery = total), never 0', (tester) async {
    final repo = FakeCourierRepository();
    await tester.pumpWidget(
      wrapScreen(
        SystemPriceScreen(
          task: pickupTask(),
          totalWeightKg: 1.10,
          repository: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repo.pricePreviewWeightKg, 1.10);
    // Default 500/kg × 1.10 = 550 weight charge + 400 pickup fee
    // = 950 shipment price and total; delivery not requested yet.
    expect(find.text('550 ريال'), findsOneWidget);
    expect(find.text('400 ريال'), findsOneWidget);
    expect(find.text('950 ريال'), findsNWidgets(2));
    expect(find.text('لم يُطلب توصيل للمنزل بعد'), findsOneWidget);
    expect(find.text('لم يحسب بعد'), findsNothing);
    expect(find.text('0 ريال'), findsNothing);
  });

  testWidgets('price screen says «لم يحسب بعد» with a retry when the '
      'preview cannot be calculated, never 0', (tester) async {
    final repo = FakeCourierRepository()
      ..pricePreviewFailure = const ServerFailure('تعذر الحساب');
    await tester.pumpWidget(
      wrapScreen(
        SystemPriceScreen(
          task: pickupTask(),
          totalWeightKg: 1.10,
          repository: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('لم يحسب بعد'), findsNWidgets(2));
    // The retry card sits below the fold now.
    await tester.scrollUntilVisible(find.text('إعادة حساب السعر'), 200);
    expect(find.text('إعادة حساب السعر'), findsOneWidget);
    expect(find.textContaining('لم يحسب السعر بعد'), findsOneWidget);
    expect(find.text('0 ريال'), findsNothing);
  });

  test('a zero total_price with a weight parses as not calculated yet', () {
    final json = weighedPickupTaskJson(totalWeight: 1.10);
    json['total_price'] = 0;
    final task = DeliveryTask.fromJson(json);
    expect(task.totalWeightKg, 1.10);
    expect(task.totalPriceRial, isNull);
    expect(task.totalFeeRial, isNull);
    final breakdown = calculatePriceBreakdown(task, 1.10);
    expect(breakdown.shipmentPriceRial, isNull);
    expect(breakdown.totalRial, isNull);
  });
}
