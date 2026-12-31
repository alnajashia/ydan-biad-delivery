import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/delivery_task_details_screen.dart';

import 'fixtures.dart';

/// Bounded pumping for screens carrying a looping brand Lottie
/// animation, which by design never lets `pumpAndSettle` settle.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('pickup flow: start → location → verify parcels → weights → '
      'price → code → success shows the SAME pickup code as branch code', (
    tester,
  ) async {
    final repo = FakeCourierRepository();
    await tester.pumpWidget(
      wrapScreen(
        DeliveryTaskDetailsScreen(task: pickupTask(), repository: repo),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('تفاصيل طلب الاستلام'), findsOneWidget);

    // «بدء مهمة الاستلام» is enabled immediately — the task moves
    // to «قيد الإنجاز» and the flow starts with the location.
    await tester.scrollUntilVisible(find.text('بدء مهمة الاستلام'), 200);
    await tester.tap(find.text('بدء مهمة الاستلام'));
    await tester.pumpAndSettle();
    expect(find.text('الموقع'), findsOneWidget);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();

    // Parcel verification inside the flow (progress + checkbox
    // per parcel), not a gate before starting.
    expect(find.text('التحقق من الطرود'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.check).at(i));
      await tester.pump();
    }
    expect(find.text('تم التحقق من 3 من 3'), findsOneWidget);
    await tester.tap(find.text('تم التحقق'));
    await tester.pumpAndSettle();

    // Weights: fields start empty («لم يوزن بعد») — the courier
    // weighs each parcel and types the real weights.
    expect(find.text('اوزان الطرود'), findsOneWidget);
    final weightFields = find.byType(TextField);
    await tester.enterText(weightFields.at(0), '2.5');
    await tester.enterText(weightFields.at(1), '1.8');
    await tester.enterText(weightFields.at(2), '2.5');
    await tester.pump();
    await tester.tap(find.text('تم ادخال الاوزان'));
    await tester.pumpAndSettle();

    // System price BEFORE the sender code: the backend preview
    // prices the weighed 6.8kg (500×6.8=3,400 + 400 pickup fee =
    // 3,800 shipment price/total) — never 0, no sender branch yet.
    expect(find.text('سعر النظام'), findsOneWidget);
    expect(find.text('سعر الشحنة'), findsOneWidget);
    expect(find.text('رسوم التوصيل إلى المنزل'), findsOneWidget);
    expect(repo.pricePreviewWeightKg, closeTo(6.8, 0.001));
    expect(find.text('3,400 ريال'), findsOneWidget);
    expect(find.text('400 ريال'), findsOneWidget);
    expect(find.text('3,800 ريال'), findsNWidgets(2));
    expect(find.text('لم يحسب بعد'), findsNothing);
    expect(find.text('0 ريال'), findsNothing);
    expect(find.text('لم تُسلَّم بعد'), findsOneWidget);
    await tester.tap(find.text('تأكيد'));
    await _pumpFrames(tester);

    // Sender code — a wrong code shows the server error inline
    // and stays on the screen…
    expect(find.text('تأكيد الاستلام'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '000000');
    await tester.pump();
    await tester.tap(find.text('تأكيد'));
    await _pumpFrames(tester);
    expect(find.text('رمز التحقق غير صحيح'), findsOneWidget);
    expect(find.text('تأكيد الاستلام'), findsOneWidget);

    // …and the right code completes the pickup. Phase 8: the
    // success screen shows the SAME code the sender gave the
    // courier, as the branch handover code.
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(repo.verifyPickupId, 12525);
    expect(repo.verifyPickupCode, '123456');
    // The total actual weight WAS sent with verify-pickup.
    expect(repo.verifyPickupActualWeightKg, closeTo(6.8, 0.001));
    expect(find.text('تم استلام الشحنة بنجاح'), findsOneWidget);
    // Success shows the backend-calculated price, and the sender
    // branch is still pending (weighing never assigns it).
    expect(find.text('4,500 ريال'), findsWidgets);
    expect(find.text('لم تُسلَّم بعد'), findsWidgets);
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('123456'), findsOneWidget);
    expect(find.text('998877'), findsNothing);
  });

  testWidgets('delivery flow: location → start-delivery → recipient code → '
      'delivered success', (tester) async {
    final repo = FakeCourierRepository();
    await tester.pumpWidget(
      wrapScreen(
        DeliveryTaskDetailsScreen(task: deliveryTask(), repository: repo),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('تفاصيل طلب التسليم'), findsOneWidget);
    expect(find.text('عبدالله جعفر'), findsWidgets);

    await tester.scrollUntilVisible(find.text('بدء مهمة التوصيل'), 200);
    await tester.tap(find.text('بدء مهمة التوصيل'));
    await tester.pumpAndSettle();
    expect(find.text('الموقع'), findsOneWidget);
    await tester.tap(find.text('تسليم الشحنة'));
    await _pumpFrames(tester);

    // start-delivery fired before the code screen opens.
    expect(repo.startDeliveryId, 12526);
    expect(find.text('تأكيد التسليم'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '654321');
    await tester.pump();
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(repo.verifyDeliveryId, 12526);
    expect(repo.verifyDeliveryCode, '654321');
    expect(find.text('تم تسليم الشحنة للمستلم بنجاح'), findsOneWidget);
  });

  testWidgets('task details shows call / WhatsApp / map actions', (
    tester,
  ) async {
    final repo = FakeCourierRepository();
    await tester.pumpWidget(
      wrapScreen(
        DeliveryTaskDetailsScreen(task: pickupTask(), repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('اتصال'), findsOneWidget);
    expect(find.text('واتساب'), findsOneWidget);
    expect(find.text('عبدالله جعفر'), findsWidgets);
    // Pickup party = the sender: his number, never the recipient's.
    expect(find.text('711222333'), findsOneWidget);
    expect(find.text('777123456'), findsNothing);
    expect(find.text('2026-12-04 - صباحاً'), findsOneWidget);
    // The address/map card sits below the fold now.
    await tester.scrollUntilVisible(find.text('عرض على الخريطة'), 200);
    expect(find.text('عرض على الخريطة'), findsOneWidget);
  });

  testWidgets('tapping a parcel opens its details', (tester) async {
    final repo = FakeCourierRepository();
    await tester.pumpWidget(
      wrapScreen(
        DeliveryTaskDetailsScreen(task: pickupTask(), repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    // The parcel rows sit below the fold; scroll until the row is
    // built, then nudge it fully into the viewport before tapping.
    await tester.scrollUntilVisible(find.text('هاتف محمول'), 200);
    await tester.drag(find.byType(ListView).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('هاتف محمول'));
    await tester.pumpAndSettle();
    expect(find.text('تفاصيل الطرد'), findsOneWidget);
    expect(find.text('إلكترونيات'), findsWidgets);
    // Unweighed parcel: «لم يوزن بعد», never 0.00 كجم.
    expect(find.text('لم يوزن بعد'), findsWidgets);
    expect(find.text('0.00 كجم'), findsNothing);
  });

  testWidgets('out-for-delivery task shows «في طريقها إلى المستلم»', (
    tester,
  ) async {
    final task = deliveryTask(status: 'out_for_delivery');
    final repo = FakeCourierRepository(tasks: [task]);
    await tester.pumpWidget(
      wrapScreen(DeliveryTaskDetailsScreen(task: task, repository: repo)),
    );
    await tester.pumpAndSettle();
    expect(find.text('في طريقها إلى المستلم'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('تأكيد التسليم'), 200);
    expect(find.text('تأكيد التسليم'), findsOneWidget);
    expect(find.text('تعذر التسليم'), findsNothing);
  });
}
