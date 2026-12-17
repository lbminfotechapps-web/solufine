import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:solufine/core/di/auth_di.dart';

import 'package:solufine/features/remark_ai/data/datasources/remark_ai_remote_datasource.dart';

import 'package:solufine/features/remark_ai/data/repositories/remark_ai_repository_impl.dart';

import 'package:solufine/features/remark_ai/domain/repositories/remark_ai_repository.dart';

import 'package:solufine/features/remark_ai/domain/usecases/generate_remark_ai_usecase.dart';

import 'package:solufine/features/remark_ai/presentation/bloc/remark_ai_bloc.dart';

Future<void> initRemarkAiDi() async {

  debugPrint('====================================');
  debugPrint('INITIALIZING REMARK AI DI');
  debugPrint('====================================');

  // ==========================================================
  // OPENAI DIO CLIENT
  // ==========================================================

  if (!sl.isRegistered<Dio>(
    instanceName: 'remarkAiDio',
  )) {

    sl.registerLazySingleton<Dio>(
      () => Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 60),
          sendTimeout: const Duration(seconds: 30),
          contentType: 'application/json',
        ),
      ),

      instanceName: 'remarkAiDio',
    );
  }

  // ==========================================================
  // REMOTE DATA SOURCE
  // ==========================================================

  if (!sl.isRegistered<RemarkAiRemoteDataSource>()) {

    sl.registerLazySingleton<RemarkAiRemoteDataSource>(
      () => RemarkAiRemoteDataSourceImpl(
        dio: sl<Dio>(
          instanceName: 'remarkAiDio',
        ),
      ),
    );
  }

  // ==========================================================
  // REPOSITORY
  // ==========================================================

  if (!sl.isRegistered<RemarkAiRepository>()) {

    sl.registerLazySingleton<RemarkAiRepository>(
      () => RemarkAiRepositoryImpl(
        sl<RemarkAiRemoteDataSource>(),
      ),
    );
  }

  // ==========================================================
  // USE CASE
  // ==========================================================

  if (!sl.isRegistered<GenerateRemarkAiUseCase>()) {

    sl.registerLazySingleton<GenerateRemarkAiUseCase>(
      () => GenerateRemarkAiUseCase(
        sl<RemarkAiRepository>(),
      ),
    );
  }

  // ==========================================================
  // BLOC
  // ==========================================================

  if (!sl.isRegistered<RemarkAiBloc>()) {

    sl.registerFactory<RemarkAiBloc>(
      () => RemarkAiBloc(
        sl<GenerateRemarkAiUseCase>(),
      ),
    );
  }

  // ==========================================================
  // VERIFY REGISTRATION
  // ==========================================================

  debugPrint(
    'DIO REGISTERED: '
    '${sl.isRegistered<Dio>(instanceName: 'remarkAiDio')}',
  );

  debugPrint(
    'DATASOURCE REGISTERED: '
    '${sl.isRegistered<RemarkAiRemoteDataSource>()}',
  );

  debugPrint(
    'REPOSITORY REGISTERED: '
    '${sl.isRegistered<RemarkAiRepository>()}',
  );

  debugPrint(
    'USECASE REGISTERED: '
    '${sl.isRegistered<GenerateRemarkAiUseCase>()}',
  );

  debugPrint(
    'REMARK AI BLOC REGISTERED: '
    '${sl.isRegistered<RemarkAiBloc>()}',
  );

  debugPrint('REMARK AI DI COMPLETED');
  debugPrint('====================================');
}