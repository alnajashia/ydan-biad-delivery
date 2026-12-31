// Courier screenshots unified to the customer design (Ahmed, 2026-12-31).
// Opt-in only:
//   flutter test --dart-define=SCREENSHOTS=true \
//     --update-goldens test/ui_screenshots_20261231_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_delivery/core/constants/app_enums.dart';
import 'package:ydan_biad_delivery/core/di/injection.dart';
import 'package:ydan_biad_delivery/core/storage/cache_helper.dart';
import 'package:ydan_biad_delivery/core/theme/app_theme.dart';
import 'package:ydan_biad_delivery/core/utils/result.dart';
import 'package:ydan_biad_delivery/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad_delivery/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad_delivery/features/auth/domain/usecases/login_usecase.dart';
import 'package:ydan_biad_delivery/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ydan_biad_delivery/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:ydan_biad_delivery/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad_delivery/features/auth/presentation/screens/change_password_screen.dart';
import 'package:ydan_biad_delivery/features/auth/presentation/screens/courier_shell.dart';
import 'package:ydan_biad_delivery/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:ydan_biad_delivery/features/auth/presentation/screens/login_screen.dart';
import 'package:ydan_biad_delivery/features/auth/presentation/screens/profile_screen.dart';
import 'package:ydan_biad_delivery/features/notifications/domain/entities/app_notification.dart';
import 'package:ydan_biad_delivery/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:ydan_biad_delivery/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/branch_transfer_trip_task.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/repositories/courier_repository.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/delivery_task_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/favorites_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/location_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/parcel_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/parcel_verification_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/parcel_weights_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/parcels_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/shipment_received_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/system_price_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/transfer_trip_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/verification_code_screen.dart';
import 'package:ydan_biad_delivery/features/theme/domain/repositories/theme_repository.dart';
import 'package:ydan_biad_delivery/features/theme/domain/usecases/load_theme_mode_usecase.dart';
import 'package:ydan_biad_delivery/features/theme/domain/usecases/save_theme_mode_usecase.dart';
import 'package:ydan_biad_delivery/features/theme/presentation/cubit/locale_cubit.dart';
import 'package:ydan_biad_delivery/features/theme/presentation/cubit/theme_cubit.dart';
import 'package:ydan_biad_delivery/l10n/app_localizations.dart';

import 'fixtures.dart';

const _enabled = bool.fromEnvironment('SCREENSHOTS');

const _user = AppUser(
  id: 7,
  fullName: 'معصوب معصوبو',
  phone: '771234567',
  gender: Gender.male,
  status: UserStatus.active,
  role: UserRole.courier,
);

final _trip = BranchTransferTripTask(
  id: 55,
  tripNumber: 'TRIP-2026-001',
  status: 'in_progress',
  sourceBranchName: 'فرع أمانة العاصمة - المدينة',
  destinationBranchName: 'فرع أمانة العاصمة - شعوب',
  sourceBranchAddress: 'شارع الزبيري',
  destinationBranchAddress: 'شارع المطار',
  destinationBranchPhone: '771234567',
  transferCode: '483920',
  shipments: const [
    TransferTripShipment(
      trackingNumber: 'YB-DO6YAO',
      recipientName: 'الحسن محمد',
      totalWeightKg: 2.5,
      parcelsCount: 2,
    ),
    TransferTripShipment(
      trackingNumber: 'YB-FZ9TVA',
      recipientName: 'أحمد محمد قاسم',
      totalWeightKg: 1.2,
      parcelsCount: 1,
    ),
  ],
);

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<AppUser?>> restoreSession() async =>
      const Success<AppUser?>(_user);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeNotificationsRepository implements NotificationsRepository {
  @override
  Future<Result<NotificationPage>> notifications({
    int page = 1,
  }) async => Success(
    NotificationPage(
      unreadCount: 2,
      items: [
        AppNotification(
          id: 1,
          title: 'مهمة استلام جديدة',
          body:
              'أُسندت إليك شحنة #YB-DO6YAO لاستلامها من المرسل، رمز التحقق عند الاستلام: 483920',
          isRead: false,
          createdAt: DateTime.now().subtract(const Duration(minutes: 43)),
        ),
        AppNotification(
          id: 2,
          title: 'مهمة توصيل جديدة',
          body: 'أُسندت إليك شحنة #YB-FZ9TVA لتوصيلها إلى المستلم',
          isRead: false,
          createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        ),
        AppNotification(
          id: 3,
          title: 'رحلة نقل بين الفروع',
          body: 'أُسندت إليك رحلة نقل TRIP-2026-001',
          isRead: true,
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ],
    ),
  );
  @override
  Future<Result<void>> markRead(int id) async => const Success(null);
  @override
  Future<Result<void>> markAllRead() async => const Success(null);
}

class _FakeThemeRepository implements ThemeRepository {
  @override
  Future<ThemeMode> loadThemeMode() async => ThemeMode.dark;
  @override
  Future<bool> saveThemeMode(ThemeMode mode) async => true;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<void> _loadFonts() async {
  final almarai = FontLoader('Almarai');
  for (final name in [
    'Almarai-Regular',
    'Almarai-Light',
    'Almarai-Bold',
    'Almarai-ExtraBold',
  ]) {
    almarai.addFont(rootBundle.load('assets/fonts/$name.ttf'));
  }
  await almarai.load();
  final icons = File(
    '${Platform.environment['HOME']}/workspace/toolchain/flutter/bin/cache/'
    'artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(await icons.readAsBytes())));
    await loader.load();
  }
}

void main() {
  if (!_enabled) {
    test('screenshots opt-in', () {}, skip: 'pass SCREENSHOTS=true');
    return;
  }
  setUpAll(() async {
    await _loadFonts();
    // flutter_map tile cache asks path_provider for a cache dir.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => '/tmp',
        );
  });

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget home, {
    Future<void> Function(WidgetTester)? act,
    bool favorite = false,
    bool light = false,
  }) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    addTearDown(() async => sl.reset());
    final prefs = await SharedPreferences.getInstance();
    final cache = CacheHelper(prefs);
    final store = await testTaskStore();
    if (favorite) await store.toggleFavorite(pickupTask().id);
    final repo = FakeCourierRepository(
      tasks: [pickupTask(), deliveryTask()],
      transferTrips: [_trip],
    );
    sl.registerSingleton<CourierRepository>(repo);
    sl.registerSingleton(store);
    sl.registerSingleton<AuthRepository>(_FakeAuthRepository());
    sl.registerFactory<NotificationsCubit>(
      () => NotificationsCubit(_FakeNotificationsRepository()),
    );
    final authRepo = _FakeAuthRepository();
    final auth = AuthCubit(
      RestoreSessionUseCase(authRepo),
      LoginUseCase(authRepo),
      LogoutUseCase(authRepo),
    );
    addTearDown(auth.close);
    await auth.appStarted();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: auth),
          BlocProvider(create: (_) => LocaleCubit(cache)),
          BlocProvider(
            create: (_) => ThemeCubit(
              LoadThemeModeUseCase(_FakeThemeRepository()),
              SaveThemeModeUseCase(_FakeThemeRepository()),
            ),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: light ? ThemeMode.light : ThemeMode.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: home,
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final ctx = tester.element(find.byType(MaterialApp));
    await tester.runAsync(() async {
      try {
        await precacheImage(
          const AssetImage('assets/images/logo_ydan_biad.png'),
          ctx,
        );
      } catch (_) {}
    });
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (act != null) await act(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../screenshots/$name.png'),
    );
  }

  testWidgets('01 login', (t) => shot(t, '01_login', const LoginScreen()));
  testWidgets(
    '30 phone error exact',
    (t) => shot(
      t,
      '30_phone_error_exact',
      const LoginScreen(),
      act: (tester) async {
        await tester.enterText(find.byType(TextFormField).first, '77783838');
        await tester.enterText(find.byType(TextFormField).at(1), '12345678');
        await tester.pump();
        await tester.tap(find.text('تسجيل الدخول').last);
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(
          find.text('رقم الهاتف ناقص، يجب أن يكون 9 أرقام'),
          findsOneWidget,
        );
      },
    ),
  );
  testWidgets(
    '02 forgot password',
    (t) => shot(
      t,
      '02_forgot_password',
      const ForgotPasswordScreen(initialPhone: '771234567'),
    ),
  );
  testWidgets('03 home', (t) => shot(t, '03_home', const CourierShell()));
  testWidgets(
    '04 assigned tasks',
    (t) => shot(
      t,
      '04_assigned_tasks',
      const CourierShell(),
      act: (tester) async {
        await tester.tap(find.bySemanticsLabel('المهام المسندة').last);
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      },
    ),
  );
  testWidgets(
    '05 notifications',
    (t) => shot(
      t,
      '05_notifications',
      const CourierShell(),
      act: (tester) async {
        await tester.tap(find.byIcon(Icons.notifications_outlined));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      },
    ),
  );
  testWidgets(
    '06 favorites',
    (t) => shot(t, '06_favorites', const FavoritesScreen(), favorite: true),
  );
  testWidgets(
    '07 profile',
    (t) => shot(t, '07_profile', const ProfileScreen()),
  );
  testWidgets(
    '08 change password',
    (t) => shot(t, '08_change_password', const ChangePasswordScreen()),
  );
  testWidgets(
    '09 pickup task details',
    (t) => shot(
      t,
      '09_pickup_task_details',
      DeliveryTaskDetailsScreen(task: pickupTask()),
    ),
  );
  testWidgets(
    '10 delivery task details',
    (t) => shot(
      t,
      '10_delivery_task_details',
      DeliveryTaskDetailsScreen(task: deliveryTask(status: 'out_for_delivery')),
    ),
  );
  testWidgets(
    '11 transfer trip details',
    (t) => shot(
      t,
      '11_transfer_trip_details',
      TransferTripDetailsScreen(trip: _trip),
    ),
  );
  testWidgets(
    '12 parcels details',
    (t) =>
        shot(t, '12_parcels_details', ParcelsDetailsScreen(task: pickupTask())),
  );
  testWidgets(
    '13 parcel details',
    (t) => shot(
      t,
      '13_parcel_details',
      ParcelDetailsScreen(parcel: pickupTask().parcels.first),
    ),
  );
  testWidgets(
    '14 parcel verification',
    (t) => shot(
      t,
      '14_parcel_verification',
      ParcelVerificationScreen(task: pickupTask(), initiallyVerified: const {}),
    ),
  );
  testWidgets(
    '15 parcel weights',
    (t) =>
        shot(t, '15_parcel_weights', ParcelWeightsScreen(task: pickupTask())),
  );
  testWidgets(
    '16 system price',
    (t) => shot(
      t,
      '16_system_price',
      SystemPriceScreen(task: pickupTask(), totalWeightKg: 6.8),
    ),
  );
  testWidgets(
    '17 pickup verification code',
    (t) => shot(
      t,
      '17_pickup_code',
      VerificationCodeScreen(
        task: pickupTask(),
        isPickup: true,
        onSubmit: (_) async => null,
        successBuilder: (_) => const SizedBox(),
      ),
    ),
  );
  testWidgets(
    '18 delivery verification code',
    (t) => shot(
      t,
      '18_delivery_code',
      VerificationCodeScreen(
        task: deliveryTask(status: 'out_for_delivery'),
        isPickup: false,
        onSubmit: (_) async => null,
        successBuilder: (_) => const SizedBox(),
      ),
    ),
  );
  testWidgets(
    '19 shipment received',
    (t) => shot(
      t,
      '19_shipment_received',
      ShipmentReceivedScreen(
        task: weighedPickupTask(),
        totalWeightKg: 6.8,
        branchConfirmationCode: '123456',
      ),
    ),
  );
  testWidgets(
    '20 shipment delivered',
    (t) => shot(
      t,
      '20_shipment_delivered',
      ShipmentDeliveredScreen(task: deliveryTask(status: 'delivered')),
    ),
  );
  testWidgets(
    '21 pickup location',
    (t) => shot(
      t,
      '21_pickup_location',
      LocationScreen(task: pickupTask(), kind: DeliveryLocationKind.pickup),
    ),
  );
  testWidgets(
    '22 delivery location',
    (t) => shot(
      t,
      '22_delivery_location',
      LocationScreen(
        task: deliveryTask(status: 'out_for_delivery'),
        kind: DeliveryLocationKind.delivery,
      ),
    ),
  );
  testWidgets(
    '23 login light (flat)',
    (t) => shot(t, '23_login_light', const LoginScreen(), light: true),
  );
  testWidgets(
    '24 home light',
    (t) => shot(t, '24_home_light', const CourierShell(), light: true),
  );
  testWidgets(
    '25 notifications light',
    (t) => shot(
      t,
      '25_notifications_light',
      const CourierShell(),
      light: true,
      act: (tester) async {
        await tester.tap(find.byIcon(Icons.notifications_outlined));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      },
    ),
  );
}
