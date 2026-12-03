import 'package:get_it/get_it.dart';

import '../../../core/network/api_client.dart';
import 'data/datasources/courier_remote_data_source.dart';
import 'data/repositories/courier_repository_impl.dart';
import 'domain/repositories/courier_repository.dart';
import 'presentation/cubit/courier_tasks_cubit.dart';

/// ShipmentDelivery feature registrations (called from `main`).
void registerCourierDependencies(GetIt sl) {
  sl.registerLazySingleton(() => CourierRemoteDataSource(sl<ApiClient>()));
  sl.registerLazySingleton<CourierRepository>(
    () => CourierRepositoryImpl(sl()),
  );
  sl.registerFactory(() => CourierTasksCubit(sl()));
}
