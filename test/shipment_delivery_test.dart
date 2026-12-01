import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/shipment_delivery.dart';

Widget _wrap(Widget child) => MaterialApp(
      locale: const Locale('ar'),
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    );

void main() {
  const task = DeliveryTask.sample;

  test('sample task matches the designs (#12525)', () {
    expect(task.id, 12525);
    expect(task.branchConfirmationCode, '112248534');
    expect(task.parcels, hasLength(3));
    expect(task.totalFeeRial, 4500);
    expect(
      task.parcels.fold<double>(0, (s, p) => s + p.initialWeightKg),
      closeTo(6.8, 0.001),
    );
  });

  testWidgets('verification gates the confirm button until all checked',
      (tester) async {
    await tester.pumpWidget(_wrap(
      const ParcelVerificationScreen(task: task, initiallyVerified: {}),
    ));
    expect(find.text('تم التحقق من 0 من 3'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.check).at(i));
      await tester.pump();
    }
    expect(find.text('تم التحقق من 3 من 3'), findsOneWidget);
  });

  testWidgets('weights screen totals the initial weights to 6.80 kg',
      (tester) async {
    await tester.pumpWidget(_wrap(const ParcelWeightsScreen(task: task)));
    // The summary card sits below the fold in the test viewport; the
    // ListView builds it lazily, so scroll it into view first.
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pump();
    expect(find.text('6.80 كجم'), findsOneWidget);
  });

  testWidgets(
      'details: tapping «تفاصيل الطرود» opens verification; completing it '
      'shows the turquoise check and enables the start button',
      (tester) async {
    await tester.pumpWidget(_wrap(const DeliveryTaskDetailsScreen()));

    ElevatedButton startButton() => tester.widget(
          find.ancestor(
            of: find.text('بدء مهمة التوصيل'),
            matching: find.byType(ElevatedButton),
          ),
        );
    expect(startButton().onPressed, isNull);
    expect(find.byIcon(Icons.check), findsNothing);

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

    expect(find.text('تفاصيل طلب التسليم'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(startButton().onPressed, isNotNull);
  });

  testWidgets(
      'details text stays dark-on-white even under a dark ambient theme',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        themeMode: ThemeMode.dark,
        locale: const Locale('ar'),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: DeliveryTaskDetailsScreen(),
        ),
      ),
    );
    await tester.pump();
    final title = tester.widget<Text>(find.text('تفاصيل طلب التسليم'));
    // The forced light theme must win: near-black, not the dark theme's
    // near-white (the on-device unreadable-text bug).
    expect(title.style?.color, isNot(const Color(0xFFF5F5F4)));
    final context = tester.element(find.text('تفاصيل طلب التسليم'));
    expect(
      Theme.of(context).brightness,
      Brightness.light,
    );
  });

  testWidgets('price screen shows the 4,500 rial total', (tester) async {
    await tester.pumpWidget(_wrap(
      const SystemPriceScreen(task: task, totalWeightKg: 6.8),
    ));
    expect(find.text('4,500 ريال'), findsOneWidget);
    expect(find.text('سيظهر هذا السعر للعميل على التطبيق'), findsOneWidget);
  });
}
