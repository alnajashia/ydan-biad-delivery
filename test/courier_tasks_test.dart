import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/errors/failure.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/assigned_tasks_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/courier_home_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/favorites_screen.dart';

import 'fixtures.dart';

/// Bounded pumping for screens carrying a looping brand Lottie
/// animation, which by design never lets `pumpAndSettle` settle.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('home shows total / done / remaining counts + current task', (
    tester,
  ) async {
    final store = await testTaskStore();
    await tester.pumpWidget(
      wrapScreen(
        CourierHomeScreen(repository: FakeCourierRepository(), store: store),
      ),
    );
    await tester.pumpAndSettle();

    // Customer-app greeting header instead of a title bar.
    expect(find.text('مرحباً'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(find.text('إجمالي المهام'), findsOneWidget);
    expect(find.text('المهام المنجزة'), findsOneWidget);
    expect(find.text('المهام المتبقية'), findsOneWidget);
    expect(find.text('المهمة الحالية'), findsOneWidget);
    // Two current tasks, none done yet ('0' twice: the done count
    // card and the favorites card).
    expect(find.text('2'), findsNWidgets(2));
    expect(find.text('0'), findsNWidgets(2));
    // Latest assigned task first (backend sorts newest-first).
    expect(find.text('YB-12525'), findsOneWidget);
    expect(find.text('عبدالله جعفر'), findsOneWidget);
    expect(find.text('المفضلة'), findsOneWidget);
  });

  testWidgets('home with no tasks shows the no-current-task state', (
    tester,
  ) async {
    final store = await testTaskStore();
    await tester.pumpWidget(
      wrapScreen(
        CourierHomeScreen(
          repository: FakeCourierRepository(tasks: []),
          store: store,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('لا توجد مهمة حالية'), findsOneWidget);
    // Three zero count cards plus the zero favorites card.
    expect(find.text('0'), findsNWidgets(4));
  });

  testWidgets('home list failure shows the error with a retry action', (
    tester,
  ) async {
    final store = await testTaskStore();
    final repo = FakeCourierRepository()
      ..listFailure = const ServerFailure('تعذر الاتصال بالخادم');
    await tester.pumpWidget(
      wrapScreen(CourierHomeScreen(repository: repo, store: store)),
    );
    await tester.pumpAndSettle();

    expect(find.text('تعذر الاتصال بالخادم'), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsWidgets);
  });

  testWidgets('home favorites shortcut opens the empty favorites list', (
    tester,
  ) async {
    final store = await testTaskStore();
    await tester.pumpWidget(
      wrapScreen(
        CourierHomeScreen(repository: FakeCourierRepository(), store: store),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('المفضلة'));
    await tester.pumpAndSettle();
    expect(find.text('المفضلة'), findsOneWidget);
    expect(find.text('لا توجد مهام مفضلة بعد'), findsOneWidget);
  });

  testWidgets(
    'assigned tasks: current filter by default, all filter lists both',
    (tester) async {
      final store = await testTaskStore();
      await tester.pumpWidget(
        wrapScreen(
          AssignedTasksScreen(
            repository: FakeCourierRepository(),
            store: store,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('المهام المسندة'), findsOneWidget);
      // Customer-app style filter tabs with counts; «المهام الحالية»
      // is the default and clearly reachable.
      expect(find.text('المهام الحالية (2)'), findsOneWidget);
      expect(find.text('الكل (2)'), findsOneWidget);
      expect(find.text('لم تُنجز (2)'), findsOneWidget);
      expect(find.text('قيد الإنجاز (0)'), findsOneWidget);
      expect(find.text('منجزة (0)'), findsOneWidget);
      expect(find.text('YB-12525'), findsOneWidget);
      expect(find.text('YB-12526'), findsOneWidget);

      await tester.ensureVisible(find.text('منجزة (0)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('منجزة (0)'));
      await _pumpFrames(tester);
      expect(find.text('لا توجد مهام بعد'), findsOneWidget);

      await tester.ensureVisible(find.text('الكل (2)'));
      await _pumpFrames(tester);
      await tester.tap(find.text('الكل (2)'));
      await tester.pumpAndSettle();
      expect(find.text('YB-12525'), findsOneWidget);
      expect(find.text('YB-12526'), findsOneWidget);
    },
  );

  testWidgets('assigned tasks: favorite toggle persists into favorites', (
    tester,
  ) async {
    final store = await testTaskStore();
    final repo = FakeCourierRepository();
    await tester.pumpWidget(
      wrapScreen(AssignedTasksScreen(repository: repo, store: store)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('favorite-12525')));
    await tester.pumpAndSettle();
    expect(store.isFavorite(12525), isTrue);

    // The favorites list (reached from home) shows the starred task.
    await tester.pumpWidget(
      wrapScreen(FavoritesScreen(repository: repo, store: store)),
    );
    await tester.pumpAndSettle();
    expect(find.text('YB-12525'), findsOneWidget);
    expect(find.text('YB-12526'), findsNothing);
  });

  testWidgets('assigned tasks failure shows the error with retry', (
    tester,
  ) async {
    final store = await testTaskStore();
    final repo = FakeCourierRepository()
      ..listFailure = const ServerFailure('تعذر الاتصال بالخادم');
    await tester.pumpWidget(
      wrapScreen(AssignedTasksScreen(repository: repo, store: store)),
    );
    await tester.pumpAndSettle();

    expect(find.text('تعذر الاتصال بالخادم'), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsWidgets);
  });
}
