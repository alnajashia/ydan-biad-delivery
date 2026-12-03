import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/errors/failure.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/cubit/courier_tasks_cubit.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/courier_home_screen.dart';

import 'fixtures.dart';

void main() {
  testWidgets('tasks home lists my pickup tasks with counts', (tester) async {
    final cubit = CourierTasksCubit(FakeCourierRepository());
    await tester.pumpWidget(
      wrapScreen(CourierHomeScreen(cubit: cubit)),
    );
    await tester.pumpAndSettle();

    expect(find.text('استلام من المرسل (1)'), findsOneWidget);
    expect(find.text('توصيل للمستلم (1)'), findsOneWidget);
    expect(find.text('#12525'), findsOneWidget);
    expect(find.text('عبدالله جعفر'), findsOneWidget);
    expect(find.text('بانتظار الاستلام'), findsOneWidget);
  });

  testWidgets('delivery tab shows delivery tasks', (tester) async {
    final cubit = CourierTasksCubit(FakeCourierRepository());
    await tester.pumpWidget(
      wrapScreen(CourierHomeScreen(cubit: cubit)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('توصيل للمستلم (1)'));
    await tester.pumpAndSettle();

    expect(find.text('#12526'), findsOneWidget);
    expect(find.text('بانتظار التسليم'), findsOneWidget);
  });

  testWidgets('empty tab shows the honest empty state', (tester) async {
    final cubit = CourierTasksCubit(FakeCourierRepository(tasks: []));
    await tester.pumpWidget(
      wrapScreen(CourierHomeScreen(cubit: cubit)),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('لا توجد مهام استلام مسندة إليك حالياً'),
      findsOneWidget,
    );
  });

  testWidgets('list failure shows the error with a retry action', (
    tester,
  ) async {
    final repo = FakeCourierRepository()
      ..listFailure = const ServerFailure('تعذر الاتصال بالخادم');
    final cubit = CourierTasksCubit(repo);
    await tester.pumpWidget(
      wrapScreen(CourierHomeScreen(cubit: cubit)),
    );
    await tester.pumpAndSettle();

    expect(find.text('تعذر الاتصال بالخادم'), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsWidgets);
  });
}
