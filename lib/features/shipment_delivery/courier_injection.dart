import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/cache_helper.dart';
import 'data/datasources/courier_remote_data_source.dart';
import 'data/datasources/courier_task_store.dart';
import 'data/repositories/courier_repository_impl.dart';
import 'domain/repositories/courier_repository.dart';

/// ShipmentDelivery feature registrations (called from `main`).
void registerCourierDependencies(GetIt sl) {
  sl.registerLazySingleton(() => CourierRemoteDataSource(sl<ApiClient>()));
  sl.registerLazySingleton(() => CourierTaskStore(sl<CacheHelper>()));
  sl.registerLazySingleton<CourierRepository>(
    () => CourierRepositoryImpl(sl(), store: sl<CourierTaskStore>()),
  );
}
