import 'package:get_it/get_it.dart';

import 'package:solufine/features/future_dealer/data/datasources/future_dealer_remote_datasource.dart';
import 'package:solufine/features/future_dealer/data/repositories/future_dealer_repository_impl.dart';
import 'package:solufine/features/future_dealer/domain/repositories/future_dealer_repository.dart';
import 'package:solufine/features/future_dealer/domain/usecases/get_future_dealers.dart';
import 'package:solufine/features/future_dealer/presentation/bloc/future_dealer_bloc.dart';

import '../api_constant/dio_client.dart';
import '../api_constant/api_client.dart';

final sl = GetIt.instance;

Future<void> initFutureDealerDi() async {
  // ============================================================
  // DATASOURCE
  // ============================================================

  sl.registerLazySingleton<FutureDealerRemoteDatasource>(
    () => FutureDealerRemoteDatasourceImpl(
      dio: sl<DioClient>().client,
      endpoint: ApiClient.getFutureDealers,
    ),
  );

  // ============================================================
  // REPOSITORY
  // ============================================================

  sl.registerLazySingleton<FutureDealerRepository>(
    () => FutureDealerRepositoryImpl(
      remoteDatasource:
          sl<FutureDealerRemoteDatasource>(),
    ),
  );

  // ============================================================
  // GET FUTURE DEALERS USE CASE
  // ============================================================

  sl.registerLazySingleton<GetFutureDealers>(
    () => GetFutureDealers(
      sl<FutureDealerRepository>(),
    ),
  );

  // ============================================================
  // BLOC
  // ============================================================

  sl.registerFactory<FutureDealerBloc>(
    () => FutureDealerBloc(
      getFutureDealers:
          sl<GetFutureDealers>(),
    ),
  );
}