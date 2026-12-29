import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/widgets/courier_shell_scope.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/delivery_task.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/delivery_task_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/shipment_received_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/system_price_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/widgets/contact_actions.dart';

import 'fixtures.dart';

void main() {
  group('28 shipment number = tracking number, never DB id', () {
    test('displayShipmentNumber uses tracking_number', () {
      expect(pickupTask().displayShipmentNumber, 'YB-12525');
      final noTracking = DeliveryTask.fromJson(
        pickupTaskJson()..['tracking_number'] = '',
      );
      expect(noTracking.displayShipmentNumber, 'رقم الشحنة غير متوفر بعد');
      expect(noTracking.displayShipmentNumber, isNot(contains('12525')));
    });

    testWidgets('details header shows tracking number, not #id', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapScreen(
          DeliveryTaskDetailsScreen(
            task: pickupTask(),
            repository: FakeCourierRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('YB-12525'), findsOneWidget);
      expect(find.textContaining('#12525'), findsNothing);
    });
  });

  group('26 price breakdown / pending', () {
    testWidgets('pending price is plain Arabic, never 0', (tester) async {
      final task = DeliveryTask.fromJson(
        pickupTaskJson()
          ..['total_price'] = null
          ..['total_weight'] = null,
      );
      await tester.pumpWidget(
        wrapScreen(SystemPriceScreen(task: task, totalWeightKg: 6.8)),
      );
      await tester.pumpAndSettle();
      expect(find.text('سعر الشحنة'), findsOneWidget);
      expect(find.text('رسوم التوصيل إلى المنزل'), findsOneWidget);
      expect(find.text('الإجمالي'), findsOneWidget);
      expect(find.text('لم يحسب بعد'), findsNWidgets(2));
      expect(find.textContaining('0 ريال'), findsNothing);
      // No explanatory box under the price details when no preview
      // was attempted (2026-12-28 no-explanations rule); the box
      // with the retry appears only while fetching / on failure.
      expect(find.textContaining('لم يحسب السعر بعد'), findsNothing);
    });

    testWidgets('received screen shows backend breakdown, no back arrow', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapScreen(
          ShipmentReceivedScreen(
            task: deliveryTask(),
            totalWeightKg: 1.2,
            branchConfirmationCode: '1234',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('YB-12526'), findsOneWidget);
      expect(find.text('2,000 ريال'), findsOneWidget);
      expect(find.text('500 ريال — يدفعها المستلم عند الاستلام'), findsOneWidget);
      expect(find.text('2,500 ريال'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward), findsNothing);
    });
  });

  group('27 Google Maps deep links', () {
    test('geo pin first, then maps search/directions with coordinates', () {
      final links = googleMapsCandidates(
        latitude: 15.3694,
        longitude: 44.1910,
        addressQuery: 'شارع حدة صنعاء',
        label: 'عبدالله جعفر',
      );
      expect(links.first.scheme, 'geo');
      expect(links.first.toString(), contains('15.3694,44.191'));
      expect(
        links[1].toString(),
        contains('google.com/maps/search/?api=1&query=15.3694%2C44.191'),
      );
      expect(links[2].toString(), contains('google.com/maps/dir/'));
      expect(links.last.toString(), contains('query='));
    });

    test('no coordinates falls back to written-address search only', () {
      final links = googleMapsCandidates(
        latitude: 0,
        longitude: 0,
        addressQuery: 'تعز الحوبان',
      );
      expect(links, hasLength(1));
      expect(links.single.scheme, 'https');
    });

    test('nothing to open when no point and no address', () {
      expect(
        googleMapsCandidates(
          latitude: null,
          longitude: null,
          addressQuery: ' ',
        ),
        isEmpty,
      );
    });
  });

  testWidgets('25 finishing pickup lands home, not inside the flow', (
    tester,
  ) async {
    var wentHome = false;
    CourierShellScope.register(() => wentHome = true);
    addTearDown(() => CourierShellScope.unregister(() {}));
    final repo = FakeCourierRepository();
    await tester.pumpWidget(
      wrapScreen(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DeliveryTaskDetailsScreen(
                      task: pickupTask(),
                      repository: repo,
                    ),
                  ),
                ),
                child: const Text('HOME'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('HOME'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('بدء مهمة الاستلام'), 200);
    await tester.tap(find.text('بدء مهمة الاستلام'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.check).at(i));
      await tester.pump();
    }
    await tester.tap(find.text('تم التحقق'));
    await tester.pumpAndSettle();
    final weightFields = find.byType(TextField);
    await tester.enterText(weightFields.at(0), '2.5');
    await tester.enterText(weightFields.at(1), '1.8');
    await tester.enterText(weightFields.at(2), '2.5');
    await tester.pump();
    await tester.tap(find.text('تم ادخال الاوزان'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(find.text('تم استلام الشحنة بنجاح'), findsOneWidget);
    // No back arrow on the last step.
    expect(find.byIcon(Icons.arrow_forward), findsNothing);
    await tester.tap(find.text('انهاء'));
    await tester.pumpAndSettle();
    expect(wentHome, isTrue);
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('تفاصيل طلب الاستلام'), findsNothing);
  });
}
