// import 'package:solufine/core/di/auth_di.dart';

// import 'package:solufine/features/visiting_card/data/datasources/visiting_card_local_data_source.dart';

// import 'package:solufine/features/visiting_card/data/repositories/visiting_card_repository_impl.dart';

// import 'package:solufine/features/visiting_card/data/utils/visiting_card_parser.dart';

// import 'package:solufine/features/visiting_card/domain/repositories/visiting_card_repository.dart';

// import 'package:solufine/features/visiting_card/domain/usecases/scan_visiting_card.dart';

// import 'package:solufine/features/visiting_card/presentation/bloc/visiting_card_bloc.dart';

// Future<void> initVisitingCardDi() async {

//   // DATA SOURCE

//   if (!sl.isRegistered<VisitingCardLocalDataSource>()) {
//     sl.registerLazySingleton<VisitingCardLocalDataSource>(
//       () => VisitingCardLocalDataSourceImpl(),
//     );
//   }

//   // PARSER

//   if (!sl.isRegistered<VisitingCardParser>()) {
//     sl.registerLazySingleton<VisitingCardParser>(
//       () => VisitingCardParser(),
//     );
//   }

//   // REPOSITORY

//   if (!sl.isRegistered<VisitingCardRepository>()) {
//     sl.registerLazySingleton<VisitingCardRepository>(
//       () => VisitingCardRepositoryImpl(
//         dataSource: sl<VisitingCardLocalDataSource>(),
//         parser: sl<VisitingCardParser>(),
//       ),
//     );
//   }

//   // USE CASE

//   if (!sl.isRegistered<ScanVisitingCard>()) {
//     sl.registerLazySingleton<ScanVisitingCard>(
//       () => ScanVisitingCard(
//         sl<VisitingCardRepository>(),
//       ),
//     );
//   }

//   // BLOC

//   if (!sl.isRegistered<VisitingCardBloc>()) {
//     sl.registerFactory<VisitingCardBloc>(
//       () => VisitingCardBloc(
//         scanVisitingCard: sl<ScanVisitingCard>(),
//       ),
//     );
//   }
// }



import 'package:dio/dio.dart';

import 'package:solufine/core/di/auth_di.dart';

import 'package:solufine/core/config/visiting_card_ai_config.dart';
import 'package:solufine/features/plant_doctor/data/datasource/plant_ai_remote_datasource.dart';

import 'package:solufine/features/visiting_card/data/datasources/visiting_card_local_data_source.dart';

import 'package:solufine/features/visiting_card/data/datasources/visiting_card_remote_data_source.dart';

import 'package:solufine/features/visiting_card/data/datasources/visiting_card_cache.dart';

import 'package:solufine/features/visiting_card/data/repositories/visiting_card_repository_impl.dart';

import 'package:solufine/features/visiting_card/domain/repositories/visiting_card_repository.dart';

import 'package:solufine/features/visiting_card/domain/usecases/scan_visiting_card.dart';

import 'package:solufine/features/visiting_card/presentation/bloc/visiting_card_bloc.dart';

Future<void> initVisitingCardDi() async {

  // ==========================================================
  // OPENAI DIO
  // ==========================================================

  if (!sl.isRegistered<Dio>(
    instanceName: 'visitingCardDio',
  )) {

    sl.registerLazySingleton<Dio>(

      () => Dio(

        BaseOptions(

          baseUrl:
              VisitingCardAiConfig.baseUrl,

          connectTimeout:
              const Duration(seconds: 30),

          sendTimeout:
              const Duration(seconds: 60),

          receiveTimeout:
              const Duration(seconds: 120),

          headers: {

            'Accept': 'application/json',

            'Content-Type': 'application/json',
          },
        ),
      ),

      instanceName: 'visitingCardDio',
    );
  }

  // ==========================================================
  // LOCAL OCR DATA SOURCE
  // ==========================================================

  if (
    !sl.isRegistered<VisitingCardLocalDataSource>()
  ) {

    sl.registerLazySingleton<
        VisitingCardLocalDataSource>(

      () => VisitingCardLocalDataSourceImpl(),
    );
  }

  // ==========================================================
  // OPENAI REMOTE DATA SOURCE
  // ==========================================================

  if (
    !sl.isRegistered<VisitingCardRemoteDataSource>()
  ) {

    sl.registerLazySingleton<
        VisitingCardRemoteDataSource>(

      () => VisitingCardRemoteDataSourceImpl(
        aiConfigDataSource: sl<PlantAiRemoteDataSource>(),

        dio: sl<Dio>(
          instanceName: 'visitingCardDio',
        ),
      ),
    );
  }

  // ==========================================================
  // VERIFIED IMAGE CACHE
  // ==========================================================

  if (!sl.isRegistered<VisitingCardCache>()) {

    sl.registerLazySingleton<VisitingCardCache>(

      () => VisitingCardCache(),
    );
  }

  // ==========================================================
  // REPOSITORY
  // ==========================================================

  if (
    !sl.isRegistered<VisitingCardRepository>()
  ) {

    sl.registerLazySingleton<
        VisitingCardRepository>(

      () => VisitingCardRepositoryImpl(

        dataSource:
            sl<VisitingCardLocalDataSource>(),

        remoteDataSource:
            sl<VisitingCardRemoteDataSource>(),

        cache:
            sl<VisitingCardCache>(),

        enableLocalOcr:
            VisitingCardAiConfig.enableLocalOcr,
      ),
    );
  }

  // ==========================================================
  // USE CASE
  // ==========================================================

  if (!sl.isRegistered<ScanVisitingCard>()) {

    sl.registerLazySingleton<ScanVisitingCard>(

      () => ScanVisitingCard(

        sl<VisitingCardRepository>(),
      ),
    );
  }

  // ==========================================================
  // BLOC
  // ==========================================================

  if (!sl.isRegistered<VisitingCardBloc>()) {

    sl.registerFactory<VisitingCardBloc>(

      () => VisitingCardBloc(

        scanVisitingCard:
            sl<ScanVisitingCard>(),
      ),
    );
  }
}