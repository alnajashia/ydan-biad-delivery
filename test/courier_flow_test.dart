import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/delivery_task_details_screen.dart';

import 'fixtures.dart';

void main() {
  testWidgets(
    'pickup flow: verify parcels → location → weights → price → code '
    '→ success shows the branch handover code',
    (tester) async {
      final repo = FakeCourierRepository();
      await tester.pumpWidget(
        wrapScreen(
          DeliveryTaskDetailsScreen(task: pickupTask(), repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('تفاصيل طلب الاستلام'), findsOneWidget);

      // The start button stays disabled until every parcel is verified.
      await tester.scrollUntilVisible(find.text('تفاصيل الطرود'), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.text('تفاصيل الطرود'));
      await tester.pumpAndSettle();
      expect(find.text('التحقق من الطرود'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byIcon(Icons.check).at(i));
        await tester.pump();
      }
      await tester.tap(find.text('تم التحقق'));
      await tester.pumpAndSettle();
      expect(find.text('تفاصيل طلب الاستلام'), findsOneWidget);

      // Start → location.
      await tester.scrollUntilVisible(find.text('بدء مهمة الاستلام'), 200);
      await tester.tap(find.text('بدء مهمة الاستلام'));
      await tester.pumpAndSettle();
      expect(find.text('الموقع'), findsOneWidget);
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();

      // Weights (prefilled from the declared weights).
      expect(find.text('اوزان الطرود'), findsOneWidget);
      await tester.tap(find.text('تم ادخال الاوزان'));
      await tester.pumpAndSettle();

      // System price.
      expect(find.text('سعر النظام'), findsOneWidget);
      expect(find.text('4,500 ريال'), findsOneWidget);
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();

      // Sender code — a wrong code shows the server error inline…
      expect(find.text('تأكيد الاستلام'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '0000');
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();
      expect(find.text('رمز التحقق غير صحيح'), findsOneWidget);

      // …and the right code completes the pickup.
      await tester.enterText(find.byType(TextField), '1234');
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();
      expect(repo.verifyPickupId, 12525);
      expect(repo.verifyPickupCode, '1234');
      expect(find.text('تم استلام الشحنة بنجاح'), findsOneWidget);
      expect(find.text('998877'), findsOneWidget);
    },
  );

  testWidgets(
    'delivery flow: location → start-delivery → recipient code → '
    'delivered success',
    (tester) async {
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
      await tester.pumpAndSettle();

      // start-delivery fired before the code screen opens.
      expect(repo.startDeliveryId, 12526);
      expect(find.text('تأكيد التسليم'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '4321');
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();
      expect(repo.verifyDeliveryId, 12526);
      expect(repo.verifyDeliveryCode, '4321');
      expect(find.text('تم تسليم الشحنة للمستلم بنجاح'), findsOneWidget);
    },
  );
}
