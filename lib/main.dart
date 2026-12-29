import 'package:flutter/material.dart';

import 'app.dart';
import 'dart:async';

import 'core/di/injection.dart';
import 'core/reference/reference_data.dart';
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
  // Reference labels: cached copy first (offline-safe), then one
  // conditional refresh in the background — never blocks startup.
  final reference = sl<ReferenceStore>()..loadCached();
  unawaited(reference.refresh());
  runApp(const YdanBiadApp());
}
