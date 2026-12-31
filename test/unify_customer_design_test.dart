// Courier design unified to the customer app (Ahmed,
// 2026-12-31): flat login (no card), customer colours/dark
// theme, pill bottom nav + circular button, greeting + bell,
// notifications auto-mark-read with no mark-all button, and
// no far-left header icons.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/theme/app_colors.dart';
import 'package:ydan_biad_delivery/core/theme/app_theme.dart';
import 'package:ydan_biad_delivery/core/utils/result.dart';
import 'package:ydan_biad_delivery/core/widgets/app_bottom_nav.dart';
import 'package:ydan_biad_delivery/features/auth/presentation/widgets/auth_card.dart';
import 'package:ydan_biad_delivery/features/notifications/domain/entities/app_notification.dart';
import 'package:ydan_biad_delivery/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:ydan_biad_delivery/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:ydan_biad_delivery/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:ydan_biad_delivery/l10n/app_localizations.dart';

class _FakeNotificationsRepository implements NotificationsRepository {
  int markAllCalls = 0;

  @override
  Future<Result<NotificationPage>> notifications({int page = 1}) async =>
      const Success(
        NotificationPage(
          unreadCount: 1,
          items: [
            AppNotification(
              id: 1,
              title: 'مهمة جديدة',
              body: 'رمز التحقق عند الاستلام: 483920',
              isRead: false,
            ),
          ],
        ),
      );

  @override
  Future<Result<void>> markRead(int id) async => const Success(null);

  @override
  Future<Result<void>> markAllRead() async {
    markAllCalls++;
    return const Success(null);
  }
}

Widget _app(Widget home) => MaterialApp(
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: home,
);

void main() {
  test('customer palette + near-black dark theme', () {
    expect(AppColors.primary, const Color(0xFFF05A1A));
    expect(AppColors.backgroundDark, const Color(0xFF101116));
    expect(AppColors.surfaceDark, const Color(0xFF191C25));
    expect(AppTheme.dark.scaffoldBackgroundColor, AppColors.backgroundDark);
  });

  test('no old hands logo anywhere in lib or assets', () {
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        expect(
          entity.readAsStringSync().contains('logo_hands'),
          isFalse,
          reason: entity.path,
        );
      }
    }
    expect(File('assets/images/logo_hands.svg').existsSync(), isFalse);
    expect(File('assets/images/logo_ydan_biad.png').existsSync(), isTrue);
  });

  testWidgets('login layout is flat: logo + title + form, no card', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const AuthCard(title: 'تسجيل الدخول', children: [TextField()])),
    );
    await tester.pump();
    expect(find.byType(Card), findsNothing);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsOneWidget);
    // No bordered container wrapping the form.
    final containers = tester.widgetList<Container>(find.byType(Container));
    for (final container in containers) {
      final decoration = container.decoration;
      if (decoration is BoxDecoration) {
        expect(decoration.border, isNull);
      }
    }
  });

  testWidgets('bottom nav: pill tabs right, circular button left, '
      'selected label only', (tester) async {
    tester.view.physicalSize = const Size(450, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        Scaffold(
          bottomNavigationBar: AppBottomNav(
            currentIndex: 0,
            onTap: (_) {},
            items: const [
              (
                'الرئيسية',
                'assets/icons/nav/house.svg',
                'assets/icons/nav/house-fill.svg',
              ),
              (
                'المهام المسندة',
                'assets/icons/nav/clipboard-text.svg',
                'assets/icons/nav/clipboard-text-fill.svg',
              ),
              (
                'الإشعارات',
                'assets/icons/nav/bell.svg',
                'assets/icons/nav/bell-fill.svg',
              ),
            ],
            actionIcon: Icons.star_outline,
            actionTooltip: 'المفضلة',
            onAction: () {},
            badges: const {2: 3},
          ),
        ),
      ),
    );
    await tester.pump();
    final bar = find.byKey(const ValueKey('bottom-nav-bar'));
    expect(bar, findsOneWidget);
    // Circular favorites button at the far left of the pill.
    expect(
      tester.getCenter(find.byTooltip('المفضلة')).dx,
      lessThan(tester.getCenter(bar).dx),
    );
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('المهام المسندة'), findsNothing);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('notifications: entering auto-marks read, no mark-all '
      'button, copy icon beside the code', (tester) async {
    final repo = _FakeNotificationsRepository();
    final cubit = NotificationsCubit(repo);
    addTearDown(cubit.close);
    await tester.pumpWidget(_app(NotificationsScreen(cubit: cubit)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(repo.markAllCalls, 1);
    expect(find.byIcon(Icons.done_all), findsNothing);
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.byIcon(Icons.copy_outlined), findsOneWidget);
    final state = cubit.state as NotificationsLoaded;
    expect(state.unreadCount, 0);
    expect(state.items.single.isRead, isTrue);
  });
}
