import 'package:solufine/core/di/auth_di.dart';

import 'package:solufine/features/visiting_card/data/datasources/visiting_card_local_data_source.dart';

import 'package:solufine/features/visiting_card/data/repositories/visiting_card_repository_impl.dart';

import 'package:solufine/features/visiting_card/data/utils/visiting_card_parser.dart';

import 'package:solufine/features/visiting_card/domain/repositories/visiting_card_repository.dart';

import 'package:solufine/features/visiting_card/domain/usecases/scan_visiting_card.dart';

import 'package:solufine/features/visiting_card/presentation/bloc/visiting_card_bloc.dart';

Future<void> initVisitingCardDi() async {

  // DATA SOURCE

  if (!sl.isRegistered<VisitingCardLocalDataSource>()) {
    sl.registerLazySingleton<VisitingCardLocalDataSource>(
      () => VisitingCardLocalDataSourceImpl(),
    );
  }

  // PARSER

  if (!sl.isRegistered<VisitingCardParser>()) {
    sl.registerLazySingleton<VisitingCardParser>(
      () => VisitingCardParser(),
    );
  }

  // REPOSITORY

  if (!sl.isRegistered<VisitingCardRepository>()) {
    sl.registerLazySingleton<VisitingCardRepository>(
      () => VisitingCardRepositoryImpl(
        dataSource: sl<VisitingCardLocalDataSource>(),
        parser: sl<VisitingCardParser>(),
      ),
    );
  }

  // USE CASE

  if (!sl.isRegistered<ScanVisitingCard>()) {
    sl.registerLazySingleton<ScanVisitingCard>(
      () => ScanVisitingCard(
        sl<VisitingCardRepository>(),
      ),
    );
  }

  // BLOC

  if (!sl.isRegistered<VisitingCardBloc>()) {
    sl.registerFactory<VisitingCardBloc>(
      () => VisitingCardBloc(
        scanVisitingCard: sl<ScanVisitingCard>(),
      ),
    );
  }
}