// import 'package:get_it/get_it.dart';

// import 'package:solufine/core/api_constant/dio_client.dart';
// import 'package:solufine/core/secure_storage/secure_storage.dart';

// // ============================================================
// // DATA SOURCE
// // ============================================================

// import 'package:solufine/features/running_expense/data/datasources/running_expense_remote_data_source.dart';

// // ============================================================
// // REPOSITORY
// // ============================================================

// import 'package:solufine/features/running_expense/data/repositories/running_expense_repository_impl.dart';

// import 'package:solufine/features/running_expense/domain/repositories/running_expense_repository.dart';

// // ============================================================
// // USE CASES
// // ============================================================

// import 'package:solufine/features/running_expense/domain/usecases/get_expense_categories.dart';

// import 'package:solufine/features/running_expense/domain/usecases/get_running_expense_list.dart';

// import 'package:solufine/features/running_expense/domain/usecases/submit_running_expense.dart';

// // ============================================================
// // BLOCS
// // ============================================================

// import 'package:solufine/features/running_expense/presentation/bloc/running_expense_bloc.dart';

// import 'package:solufine/features/running_expense/presentation/bloc/running_expense_list_bloc.dart';

// // ============================================================
// // GET IT INSTANCE
// // ============================================================

// final GetIt sl = GetIt.instance;

// // ============================================================
// // INITIALIZE RUNNING EXPENSE DEPENDENCIES
// // ============================================================

// Future<void> initRunningExpenseDi() async {

//   // ============================================================
//   // 1. SECURE STORAGE
//   // ============================================================

//   if (!sl.isRegistered<SecureStorage>()) {

//     sl.registerLazySingleton<SecureStorage>(

//       () => SecureStorage.instance,
//     );
//   }

//   // ============================================================
//   // 2. DATA SOURCE
//   // ============================================================

//   if (!sl.isRegistered<RunningExpenseRemoteDataSource>()) {

//     sl.registerLazySingleton<
//         RunningExpenseRemoteDataSource>(

//       () => RunningExpenseRemoteDataSourceImpl(

//         dioClient: DioClient(),
//       ),
//     );
//   }

//   // ============================================================
//   // 3. REPOSITORY
//   // ============================================================

//   if (!sl.isRegistered<RunningExpenseRepository>()) {

//     sl.registerLazySingleton<
//         RunningExpenseRepository>(

//       () => RunningExpenseRepositoryImpl(

//         remoteDataSource:
//             sl<RunningExpenseRemoteDataSource>(),
//       ),
//     );
//   }

//   // ============================================================
//   // 4. GET EXPENSE CATEGORY USE CASE
//   // ============================================================

//   if (!sl.isRegistered<GetExpenseCategories>()) {

//     sl.registerLazySingleton<GetExpenseCategories>(

//       () => GetExpenseCategories(

//         sl<RunningExpenseRepository>(),
//       ),
//     );
//   }

//   // ============================================================
//   // 5. GET EXPENSE LIST USE CASE
//   // ============================================================

//   if (!sl.isRegistered<GetRunningExpenseList>()) {

//     sl.registerLazySingleton<GetRunningExpenseList>(

//       () => GetRunningExpenseList(

//         sl<RunningExpenseRepository>(),
//       ),
//     );
//   }

//   // ============================================================
//   // 6. SUBMIT EXPENSE USE CASE
//   // ============================================================

//   if (!sl.isRegistered<SubmitRunningExpense>()) {

//     sl.registerLazySingleton<SubmitRunningExpense>(

//       () => SubmitRunningExpense(

//         sl<RunningExpenseRepository>(),
//       ),
//     );
//   }

//   // ============================================================
//   // 7. ADD RUNNING EXPENSE BLOC
//   // ============================================================

//   if (!sl.isRegistered<RunningExpenseBloc>()) {

//     sl.registerFactory<RunningExpenseBloc>(

//       () => RunningExpenseBloc(

//         getExpenseCategories:
//             sl<GetExpenseCategories>(),

//         submitRunningExpense:
//             sl<SubmitRunningExpense>(),
//       ),
//     );
//   }

//   // ============================================================
//   // 8. RUNNING EXPENSE LIST BLOC
//   // ============================================================

//   if (!sl.isRegistered<RunningExpenseListBloc>()) {

//     sl.registerFactory<RunningExpenseListBloc>(

//       () => RunningExpenseListBloc(

//         getRunningExpenseList:
//             sl<GetRunningExpenseList>(),
//       ),
//     );
//   }
// }


import 'package:get_it/get_it.dart';

import 'package:solufine/core/api_constant/dio_client.dart';
import 'package:solufine/core/secure_storage/secure_storage.dart';

import 'package:solufine/features/running_expense/data/datasources/running_expense_remote_data_source.dart';

import 'package:solufine/features/running_expense/data/repositories/running_expense_repository_impl.dart';

import 'package:solufine/features/running_expense/domain/repositories/running_expense_repository.dart';

import 'package:solufine/features/running_expense/domain/usecases/get_expense_categories.dart';

import 'package:solufine/features/running_expense/domain/usecases/get_running_expense_list.dart';

import 'package:solufine/features/running_expense/domain/usecases/submit_running_expense.dart';

// NEW IMPORT

import 'package:solufine/features/running_expense/domain/usecases/update_running_expense_status.dart';

import 'package:solufine/features/running_expense/presentation/bloc/running_expense_bloc.dart';

import 'package:solufine/features/running_expense/presentation/bloc/running_expense_list_bloc.dart';

final GetIt sl = GetIt.instance;

Future<void> initRunningExpenseDi() async {

  // ============================================================
  // SECURE STORAGE
  // ============================================================

  if (!sl.isRegistered<SecureStorage>()) {
    sl.registerLazySingleton<SecureStorage>(
      () => SecureStorage.instance,
    );
  }

  // ============================================================
  // REMOTE DATA SOURCE
  // ============================================================

  if (!sl.isRegistered<
      RunningExpenseRemoteDataSource>()) {

    sl.registerLazySingleton<
        RunningExpenseRemoteDataSource>(
      () => RunningExpenseRemoteDataSourceImpl(
        dioClient: DioClient(),
      ),
    );
  }

  // ============================================================
  // REPOSITORY
  // ============================================================

  if (!sl.isRegistered<
      RunningExpenseRepository>()) {

    sl.registerLazySingleton<
        RunningExpenseRepository>(
      () => RunningExpenseRepositoryImpl(
        remoteDataSource:
            sl<RunningExpenseRemoteDataSource>(),
      ),
    );
  }

  // ============================================================
  // GET CATEGORY USE CASE
  // ============================================================

  if (!sl.isRegistered<GetExpenseCategories>()) {
    sl.registerLazySingleton<GetExpenseCategories>(
      () => GetExpenseCategories(
        sl<RunningExpenseRepository>(),
      ),
    );
  }

  // ============================================================
  // GET EXPENSE LIST USE CASE
  // ============================================================

  if (!sl.isRegistered<GetRunningExpenseList>()) {
    sl.registerLazySingleton<GetRunningExpenseList>(
      () => GetRunningExpenseList(
        sl<RunningExpenseRepository>(),
      ),
    );
  }

  // ============================================================
  // SUBMIT EXPENSE USE CASE
  // ============================================================

  if (!sl.isRegistered<SubmitRunningExpense>()) {
    sl.registerLazySingleton<SubmitRunningExpense>(
      () => SubmitRunningExpense(
        sl<RunningExpenseRepository>(),
      ),
    );
  }

  // ============================================================
  // NEW: UPDATE EXPENSE STATUS USE CASE
  // ============================================================

  if (!sl.isRegistered<
      UpdateRunningExpenseStatus>()) {

    sl.registerLazySingleton<
        UpdateRunningExpenseStatus>(
      () => UpdateRunningExpenseStatus(
        sl<RunningExpenseRepository>(),
      ),
    );
  }

  // ============================================================
  // ADD EXPENSE BLOC
  // ============================================================

  if (!sl.isRegistered<RunningExpenseBloc>()) {
    sl.registerFactory<RunningExpenseBloc>(
      () => RunningExpenseBloc(

        getExpenseCategories:
            sl<GetExpenseCategories>(),

        submitRunningExpense:
            sl<SubmitRunningExpense>(),
      ),
    );
  }

  // ============================================================
  // EXPENSE LIST BLOC
  // ============================================================

  if (!sl.isRegistered<RunningExpenseListBloc>()) {
    sl.registerFactory<RunningExpenseListBloc>(
      () => RunningExpenseListBloc(
        getRunningExpenseList:
            sl<GetRunningExpenseList>(),
      ),
    );
  }
}