import 'dart:convert';

import 'package:dio/dio.dart';

import '../../domain/entities/expense_category_entity.dart';
import '../../domain/entities/running_expense_entity.dart';
import '../../domain/entities/running_expense_list_entity.dart';
import '../../domain/entities/running_expense_query.dart';

import '../../domain/repositories/running_expense_repository.dart';

import '../datasources/running_expense_remote_data_source.dart';

class RunningExpenseRepositoryImpl
    implements RunningExpenseRepository {

  final RunningExpenseRemoteDataSource remoteDataSource;

  RunningExpenseRepositoryImpl({
    required this.remoteDataSource,
  });

  // ============================================================
  // ERROR HANDLING
  // ============================================================

  String _getErrorMessage(DioException error) {
    dynamic response = error.response?.data;

    // PARSE STRING RESPONSE

    if (response is String) {
      try {
        response = jsonDecode(response);
      } catch (_) {
        response = null;
      }
    }

    // GET SERVER ERROR MESSAGE

    if (response is Map) {
      final message =
          response['message']?.toString().trim();

      if (message != null && message.isNotEmpty) {
        return message;
      }
    }

    // SUPPORT TRANSFORM TIMEOUT IN NEW DIO VERSIONS

    if (error.type.name == 'transformTimeout') {
      return 'Response processing timed out. '
          'Please refresh before retrying.';
    }

    // HANDLE DIO EXCEPTION TYPES

    switch (error.type) {

      case DioExceptionType.connectionTimeout:
        return 'Connection timeout. Please try again.';

      case DioExceptionType.sendTimeout:
        return 'Request timed out. '
            'Please refresh before retrying.';

      case DioExceptionType.receiveTimeout:
        return 'Server response timed out. '
            'Please refresh before retrying.';

      case DioExceptionType.connectionError:
        return 'Unable to connect to server.';

      case DioExceptionType.badCertificate:
        return 'Invalid server certificate.';

      case DioExceptionType.cancel:
        return 'Request cancelled.';

      case DioExceptionType.badResponse:

        // HTTP STATUS CODE

        switch (error.response?.statusCode) {

          case 400:
            return 'Invalid request.';

          case 401:
            return 'Session expired. Please login again.';

          case 403:
            return 'You do not have permission.';

          case 404:
            return 'Record or API not found.';

          case 409:
            return 'Expense already processed. Please refresh.';

          case 422:
            return 'Invalid request parameters.';

          case 429:
            return 'Too many requests. Please try again later.';

          case 500:
            return 'Internal server error.';

          case 502:
            return 'Bad gateway. Please try again later.';

          case 503:
            return 'Server temporarily unavailable.';

          default:
            return 'Server request failed.';
        }

      case DioExceptionType.unknown:
        return 'Something went wrong. Please try again.';

      // FIX: HANDLE ADDITIONAL DIO EXCEPTION TYPES

      default:
        return 'Something went wrong. Please try again.';
    }
  }

  // ============================================================
  // GET EXPENSE CATEGORIES
  // ============================================================

  @override
  Future<List<ExpenseCategoryEntity>>
      getExpenseCategories() async {

    try {
      return await remoteDataSource
          .getExpenseCategories();

    } on DioException catch (e) {
      throw Exception(
        _getErrorMessage(e),
      );
    }
  }

  // ============================================================
  // GET EXPENSE LIST
  // ============================================================

  @override
  Future<List<RunningExpenseListEntity>>
      getRunningExpenseList({
    required RunningExpenseQuery query,
    required int startLimit,
  }) async {

    try {
      return await remoteDataSource
          .getRunningExpenseList(
        query: query,
        startLimit: startLimit,
      );

    } on DioException catch (e) {
      throw Exception(
        _getErrorMessage(e),
      );
    }
  }

  // ============================================================
  // ADD EXPENSE
  // ============================================================

  @override
  Future<String> submitRunningExpense(
    RunningExpenseEntity expense,
  ) async {

    try {
      return await remoteDataSource
          .submitRunningExpense(expense);

    } on DioException catch (e) {
      throw Exception(
        _getErrorMessage(e),
      );
    }
  }

  // ============================================================
  // APPROVE / REJECT EXPENSE
  // ============================================================

  @override
  Future<String> updateExpenseStatus({
    required String userId,
    required String expenseId,
    required String expenseStatus,
  }) async {

    try {
      return await remoteDataSource
          .updateExpenseStatus(
        userId: userId,
        expenseId: expenseId,
        expenseStatus: expenseStatus,
      );

    } on DioException catch (e) {
      throw Exception(
        _getErrorMessage(e),
      );
    }
  }
}