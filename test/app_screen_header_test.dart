import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/theme/app_theme.dart';
import 'package:ydan_biad_delivery/core/widgets/app_screen_header.dart';

/// Ahmed's header rule (2026-12-31): every screen header is ONE
/// row — back button at the start edge (right in Arabic RTL)
/// and title centred, with NOTHING at the far-left edge: no
/// decorative icon and no header actions anywhere.
void main() {
  Future<void> pumpHeader(
    WidgetTester tester,
    AppScreenHeader header, {
    double width = 360,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(appBar: header, body: const SizedBox()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final title = find.byKey(const ValueKey('app-screen-header-title'));
  final back = find.byKey(const ValueKey('app-screen-header-back'));
  final icon = find.byKey(const ValueKey('app-screen-header-icon'));

  testWidgets('pushed screen: back right, title centred, nothing '
      'at the far-left edge, all in one row', (tester) async {
    await pumpHeader(tester, const AppScreenHeader(title: 'تفاصيل الرحلة'));

    final titleCentre = tester.getCenter(title);
    final backCentre = tester.getCenter(back);

    expect(titleCentre.dx, closeTo(180, 1));
    expect(backCentre.dx, greaterThan(titleCentre.dx));
    expect(backCentre.dx, greaterThan(300));
    // No far-left icon of any kind.
    expect(icon, findsNothing);
    expect(find.byType(IconButton), findsOneWidget);
    expect(backCentre.dy, closeTo(titleCentre.dy, 1));
    expect(tester.getSize(find.byType(AppScreenHeader)).height, 64);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tab screen: no back button, title still centred, '
      'no far-left icon', (tester) async {
    await pumpHeader(
      tester,
      const AppScreenHeader(title: 'حسابي', showBack: false),
    );

    expect(back, findsNothing);
    expect(tester.getCenter(title).dx, closeTo(180, 1));
    expect(icon, findsNothing);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('narrow width: title stays centred, back stays, '
      'still no far-left icon', (tester) async {
    await pumpHeader(
      tester,
      const AppScreenHeader(title: 'التحقق من الشحنات'),
      width: 320,
    );

    expect(icon, findsNothing);
    expect(back, findsOneWidget);
    expect(tester.getCenter(title).dx, closeTo(160, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('back button pops the pushed screen', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const Directionality(
                      textDirection: TextDirection.rtl,
                      child: Scaffold(
                        appBar: AppScreenHeader(title: 'تفاصيل الرحلة'),
                        body: SizedBox(),
                      ),
                    ),
                  ),
                ),
                child: const Text('افتح'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(find.text('تفاصيل الرحلة'), findsOneWidget);

    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.text('تفاصيل الرحلة'), findsNothing);
    expect(find.text('افتح'), findsOneWidget);
  });

  test('every screen header in lib goes through AppScreenHeader', () {
    final offenders = <String>[];
    var headers = 0;
    // Screens with no header bar by design: login (logo + centred
    // title + form), the shell (bottom navigation; each tab
    // carries its own one-row header), and the entry splash in
    // app.dart. Delivery-flow screens get their header from
    // DeliveryScaffold in delivery_chrome.dart.
    const noHeaderBar = {
      'lib/features/auth/presentation/screens/login_screen.dart',
      // Flat login layout (logo + title + form, no header bar).
      'lib/features/auth/presentation/widgets/auth_card.dart',
      'lib/features/auth/presentation/screens/courier_shell.dart',
      // Home carries the customer greeting + bell row instead
      // of a header bar (Ahmed, 2026-12-31).
      'lib/features/shipment_delivery/presentation/screens/courier_home_screen.dart',
      'lib/app.dart',
    };
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      if (source.contains('AppBar(')) {
        offenders.add('${entity.path}: raw AppBar');
      }
      headers += 'appBar:'.allMatches(source).length;
      final appBars = RegExp(
        r'appBar:\s*(?:const\s+)?(\w+)',
      ).allMatches(source).map((m) => m.group(1));
      for (final kind in appBars) {
        if (kind != 'AppScreenHeader') {
          offenders.add('${entity.path}: appBar is $kind');
        }
      }
      // DeliveryScaffold( screens get the one-row header from
      // delivery_chrome.dart, so only a bare Scaffold( counts.
      if (RegExp(r'(?<!Delivery)Scaffold\(').hasMatch(source) &&
          !source.contains('appBar:') &&
          !noHeaderBar.contains(entity.path)) {
        offenders.add('${entity.path}: Scaffold without a header');
      }
    }
    expect(offenders, isEmpty);
    // Assigned tasks + notifications tabs, favorites,
    // task details, transfer-trip details, profile,
    // change/forgot password, DeliveryScaffold, full-screen map.
    expect(headers, 10);
  });
}
