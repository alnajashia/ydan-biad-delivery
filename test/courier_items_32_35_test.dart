import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/theme/app_colors.dart';
import 'package:ydan_biad_delivery/core/theme/app_theme.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/delivery_task.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/delivery_task_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/location_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/parcels_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/widgets/delivery_chrome.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/widgets/task_card.dart';
import 'package:ydan_biad_delivery/l10n/app_localizations.dart';

import 'fixtures.dart';

Widget wrapThemed(Widget child, {required bool dark}) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: dark ? ThemeMode.dark : ThemeMode.light,
  home: child,
);

void main() {
  group('32 night mode applies on courier pages/cards', () {
    testWidgets('dark: task card is a dark surface, not white', (
      tester,
    ) async {
      final store = await testTaskStore();
      await tester.pumpWidget(
        wrapThemed(
          Scaffold(
            body: TaskCard(
              task: pickupTask(),
              store: store,
              onTap: () {},
              onFavoriteChanged: () {},
            ),
          ),
          dark: true,
        ),
      );
      await tester.pumpAndSettle();
      final card = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(DeliveryCard),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = card.decoration! as BoxDecoration;
      expect(decoration.color, AppColors.surfaceDark);
      expect(decoration.color, isNot(AppColors.white));
      // Tracking number and sender name render (dark-theme text on
      // the dark card — no longer white-on-white).
      expect(find.text('YB-12525'), findsOneWidget);
      expect(find.text('عبدالله جعفر'), findsOneWidget);
    });

    testWidgets('dark: delivery scaffold does not force light', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapThemed(
          const DeliveryScaffold(
            title: 'الموقع',
            children: [Text('محتوى')],
          ),
          dark: true,
        ),
      );
      await tester.pumpAndSettle();
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, AppColors.surfaceDark);
    });

    testWidgets('light: card stays white as designed', (tester) async {
      final store = await testTaskStore();
      await tester.pumpWidget(
        wrapThemed(
          Scaffold(
            body: TaskCard(
              task: pickupTask(),
              store: store,
              onTap: () {},
              onFavoriteChanged: () {},
            ),
          ),
          dark: false,
        ),
      );
      await tester.pumpAndSettle();
      final card = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(DeliveryCard),
              matching: find.byType(Container),
            )
            .first,
      );
      expect((card.decoration! as BoxDecoration).color, AppColors.white);
    });
  });

  group('33 sender location on the location page', () {
    test('saved-address point on the customer record is used', () {
      final json = pickupTaskJson()
        ..['pickup_latitude'] = null
        ..['pickup_longitude'] = null
        ..['customer'] = {
          'latitude': 13.5789,
          'longitude': 44.0213,
          'user': {'full_name': 'عبدالله جعفر', 'phone': '711222333'},
        };
      final task = DeliveryTask.fromJson(json);
      expect(task.hasCoordinates, isTrue);
      expect(task.latitude, 13.5789);
      expect(task.longitude, 44.0213);
    });

    test('flat sender coordinates are used; half a point is none', () {
      final flat = DeliveryTask.fromJson(
        pickupTaskJson()
          ..['pickup_latitude'] = null
          ..['pickup_longitude'] = null
          ..['sender_latitude'] = 15.1
          ..['sender_longitude'] = 44.2,
      );
      expect(flat.hasCoordinates, isTrue);

      final half = DeliveryTask.fromJson(
        pickupTaskJson()
          ..['pickup_latitude'] = 15.1
          ..['pickup_longitude'] = null,
      );
      expect(half.hasCoordinates, isFalse);
      expect(half.latitude, isNull);
    });

    testWidgets('no coordinates: written address opens on the map', (
      tester,
    ) async {
      final task = DeliveryTask.fromJson(
        pickupTaskJson()
          ..['pickup_latitude'] = null
          ..['pickup_longitude'] = null,
      );
      await tester.pumpWidget(
        wrapScreen(
          LocationScreen(task: task, kind: DeliveryLocationKind.pickup),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('لا تتوفر إحداثيات'), findsNothing);
      expect(find.text('عرض العنوان على الخريطة'), findsOneWidget);
      expect(find.textContaining('شارع حدة'), findsOneWidget);
    });

    testWidgets('coordinates present: pin map shows, no fallback', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapScreen(
          LocationScreen(
            task: pickupTask(),
            kind: DeliveryLocationKind.pickup,
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(DeliveryMapPreview), findsOneWidget);
      expect(find.text('عرض العنوان على الخريطة'), findsNothing);
      expect(find.textContaining('لم يحدد العميل نقطة'), findsNothing);
    });
  });

  group('34 «تفاصيل الطرود» opens parcel details, not verification', () {
    testWidgets('details tile opens read-only parcels details', (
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
      await tester.scrollUntilVisible(find.text('تفاصيل الطرود'), 200);
      await tester.tap(find.text('تفاصيل الطرود'));
      await tester.pumpAndSettle();
      expect(find.byType(ParcelsDetailsScreen), findsOneWidget);
      // Read-only contents: types, counts, pending weight.
      expect(find.text('إلكترونيات'), findsWidgets);
      expect(find.text('هاتف محمول'), findsWidgets);
      expect(find.text('لم يوزن بعد'), findsWidgets);
      // Not the verification checklist.
      expect(find.text('تم التحقق'), findsNothing);
      expect(find.textContaining('يرجى التحقق'), findsNothing);
    });

    testWidgets('verification stays reachable from its own action', (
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
      await tester.scrollUntilVisible(find.text('التحقق من الطرود'), 200);
      await tester.tap(find.text('التحقق من الطرود'));
      await tester.pumpAndSettle();
      expect(find.textContaining('يرجى التحقق من جميع الطرود'), findsOneWidget);
    });
  });

  group('35 weight/price update for the courier after weighing', () {
    test('stale unweighed copy never erases the weighed cache', () async {
      final store = await testTaskStore();
      await store.cacheTasks([weighedPickupTask()]);
      // A list fetch that started before verify-pickup lands late,
      // still awaiting-pickup and unweighed.
      await store.cacheTasks([pickupTask()]);
      final cached = store.cachedTasks.single;
      expect(cached.totalWeightKg, 6.8);
      expect(cached.totalPriceRial, 4500);
      expect(cached.status.name, 'toSourceBranch');
    });

    test('mergedWith keeps the weighed copy over a stale live copy', () async {
      final store = await testTaskStore();
      await store.cacheTasks([weighedPickupTask()]);
      final merged = store.mergedWith([pickupTask()]);
      expect(merged.single.totalWeightKg, 6.8);
      expect(merged.single.totalPriceRial, 4500);
    });

    test('verify response without relations keeps sender and route', () {
      // What verify-pickup actually returns: shipment fresh with
      // parcels/schedule only — no customer, no branches.
      final json = weighedPickupTaskJson()
        ..remove('sender_name')
        ..remove('sender_phone')
        ..remove('receiver_branch')
        ..['pickup_area_name'] = null
        ..['pickup_address'] = null
        ..['pickup_latitude'] = null
        ..['pickup_longitude'] = null;
      final updated = DeliveryTask.fromJson(json).withFallbackFrom(
        pickupTask(),
      );
      expect(updated.totalWeightKg, 6.8);
      expect(updated.totalPriceRial, 4500);
      expect(updated.senderName, 'عبدالله جعفر');
      expect(updated.senderPhone, '711222333');
      expect(updated.receiverBranchName, 'تعز');
      expect(updated.hasCoordinates, isTrue);
    });

    testWidgets('weighed task card shows weight and price', (tester) async {
      final store = await testTaskStore();
      await tester.pumpWidget(
        wrapScreen(
          Scaffold(
            body: TaskCard(
              task: weighedPickupTask(),
              store: store,
              onTap: () {},
              onFavoriteChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('6.80'), findsOneWidget);
      expect(find.textContaining('4,500'), findsOneWidget);
      expect(find.text('لم يوزن بعد'), findsNothing);
      expect(find.text('لم يحسب بعد'), findsNothing);
    });
  });
}
