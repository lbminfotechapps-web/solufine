import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'package:solufine/core/api_constant/dio_client.dart';
import 'package:solufine/core/utility/plant_image_picker.dart';

import 'package:solufine/features/plant_doctor/data/datasource/plant_ai_remote_datasource.dart';
import 'package:solufine/features/plant_doctor/data/datasource/plant_openai_service.dart';
import 'package:solufine/features/plant_doctor/data/datasource/plant_product_remote_datasource.dart';

import 'package:solufine/features/plant_doctor/data/repository/plant_doctor_repository_impl.dart';

import 'package:solufine/features/plant_doctor/domain/repositories/plant_doctor_repository.dart';

import 'package:solufine/features/plant_doctor/domain/usecases/analyze_plant_usecase.dart';

import 'package:solufine/features/plant_doctor/presentation/bloc/plant_doctor_bloc.dart';
final GetIt sl = GetIt.instance;

Future<void> initPlantDoctorDi() async {
  // ============================================================
  // DIO CLIENT - EXISTING BACKEND API
  // ============================================================

  if (!sl.isRegistered<DioClient>()) {
    sl.registerLazySingleton<DioClient>(
      () => DioClient(),
    );
  }

  // ============================================================
  // IMAGE PICKER
  // ============================================================

  if (!sl.isRegistered<PlantImagePicker>()) {
    sl.registerLazySingleton<PlantImagePicker>(
      () => PlantImagePicker(),
    );
  }

  // ============================================================
  // OPENAI DIO - SEPARATE INSTANCE
  // ============================================================

  if (!sl.isRegistered<Dio>(
    instanceName: 'plantDoctorOpenAiDio',
  )) {
    sl.registerLazySingleton<Dio>(
      () => Dio(
        BaseOptions(
          baseUrl: 'https://api.openai.com/v1/',

          connectTimeout: const Duration(seconds: 20),

          receiveTimeout: const Duration(seconds: 90),

          sendTimeout: const Duration(seconds: 60),

          responseType: ResponseType.json,

          followRedirects: false,

          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      ),

      instanceName: 'plantDoctorOpenAiDio',
    );
  }

  // ============================================================
  // PLANT OPENAI SERVICE
  // ============================================================

  if (!sl.isRegistered<PlantOpenAiService>()) {
    sl.registerLazySingleton<PlantOpenAiService>(
      () => PlantOpenAiService(
        dio: sl<Dio>(
          instanceName: 'plantDoctorOpenAiDio',
        ),
      ),
    );
  }

  // ============================================================
  // PLANT AI REMOTE DATA SOURCE
  // ============================================================

  if (!sl.isRegistered<PlantAiRemoteDataSource>()) {
    sl.registerLazySingleton<PlantAiRemoteDataSource>(
      () => PlantAiRemoteDataSourceImpl(
        dioClient: sl<DioClient>(),
      ),
    );
  }

  // ============================================================
  // PLANT PRODUCT REMOTE DATA SOURCE
  // ============================================================

  if (!sl.isRegistered<PlantProductRemoteDataSource>()) {
    sl.registerLazySingleton<PlantProductRemoteDataSource>(
      () => PlantProductRemoteDataSourceImpl(
        dioClient: sl<DioClient>(),
      ),
    );
  }

  // ============================================================
  // PLANT DOCTOR REPOSITORY
  // ============================================================

  if (!sl.isRegistered<PlantDoctorRepository>()) {
    sl.registerLazySingleton<PlantDoctorRepository>(
      () => PlantDoctorRepositoryImpl(
        aiRemoteDataSource: sl<PlantAiRemoteDataSource>(),

        productRemoteDataSource:
            sl<PlantProductRemoteDataSource>(),
      ),
    );
  }

  // ============================================================
  // ANALYZE PLANT USE CASE
  // ============================================================

  if (!sl.isRegistered<AnalyzePlantUseCase>()) {
    sl.registerLazySingleton<AnalyzePlantUseCase>(
      () => AnalyzePlantUseCase(
        sl<PlantDoctorRepository>(),
      ),
    );
  }

  // ============================================================
  // PLANT DOCTOR BLOC
  // ============================================================

  if (!sl.isRegistered<PlantDoctorBloc>()) {
    sl.registerFactory<PlantDoctorBloc>(
      () => PlantDoctorBloc(
        analyzePlantUseCase: sl<AnalyzePlantUseCase>(),

        imagePicker: sl<PlantImagePicker>(),

        plantOpenAiService: sl<PlantOpenAiService>(),
      ),
    );
  }


}