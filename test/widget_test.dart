import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_delivery/app.dart';
import 'package:ydan_biad_delivery/core/di/injection.dart';
import 'package:ydan_biad_delivery/core/storage/cache_helper.dart';
import 'package:ydan_biad_delivery/features/auth/auth_injection.dart';
import 'package:ydan_biad_delivery/features/notifications/notifications_injection.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/courier_injection.dart';
import 'package:ydan_biad_delivery/features/theme/presentation/cubit/locale_cubit.dart';
import 'package:ydan_biad_delivery/features/theme/theme_injection.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    // Secure storage has no platform implementation in the test
    // environment; mock its channel with "nothing stored" so the
    // session-restore future can complete (an unmocked channel
    // deadlocks the fake-async zone of testWidgets).
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async => null,
        );
    await Injection.init();
    registerThemeDependencies(sl);
    sl.registerFactory(() => LocaleCubit(sl<CacheHelper>()));
    registerAuthDependencies(sl);
    registerCourierDependencies(sl);
    registerNotificationsDependencies(sl);
  });

  testWidgets('App boots to the login screen when there is no session', (
    tester,
  ) async {
    await tester.pumpWidget(const YdanBiadApp());
    await tester.pumpAndSettle();

    // No stored session (secure storage is empty/unavailable in the
    // test environment) → the auth gate lands on login, and no task
    // or sample data is shown anywhere.
    expect(find.text('تسجيل الدخول'), findsWidgets);
    expect(find.text('رقم الهاتف'), findsOneWidget);
    expect(find.text('كلمة المرور'), findsOneWidget);
  });
}
