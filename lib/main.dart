import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'core/storage/cache_helper.dart';
import 'features/auth/auth_injection.dart';
import 'features/notifications/notifications_injection.dart';
import 'features/shipment_delivery/courier_injection.dart';
import 'features/theme/presentation/cubit/locale_cubit.dart';
import 'features/theme/theme_injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Injection.init();
  registerThemeDependencies(sl);
  sl.registerFactory(() => LocaleCubit(sl<CacheHelper>()));
  registerAuthDependencies(sl);
  registerCourierDependencies(sl);
  registerNotificationsDependencies(sl);
  runApp(const YdanBiadApp());
}
