import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http_parser/http_parser.dart';

import 'package:solufine/core/api_constant/api_client.dart';
import 'package:solufine/core/api_constant/dio_client.dart';

import '../../domain/entities/running_expense_entity.dart';
import '../../domain/entities/running_expense_query.dart';

import '../models/expense_category_model.dart';
import '../models/running_expense_list_model.dart';

// ============================================================
// ABSTRACT DATA SOURCE
// ============================================================

abstract class RunningExpenseRemoteDataSource {
  Future<List<ExpenseCategoryModel>>
      getExpenseCategories();

  Future<List<RunningExpenseListModel>>
      getRunningExpenseList({
    required RunningExpenseQuery query,
    required int startLimit,
  });

  Future<String> submitRunningExpense(
    RunningExpenseEntity expense,
  );

  // NEW API

  Future<String> updateExpenseStatus({
    required String userId,
    required String expenseId,
    required String expenseStatus,
  });


}

// ============================================================
// DATA SOURCE IMPLEMENTATION
// ============================================================

class RunningExpenseRemoteDataSourceImpl
    implements RunningExpenseRemoteDataSource {
  final DioClient dioClient;

  RunningExpenseRemoteDataSourceImpl({
    required this.dioClient,
  });

  // ============================================================
  // PARSE RESPONSE
  // ============================================================

  Map<String, dynamic> _parseResponse(
    dynamic response,
  ) {
    if (response is String) {
      response = jsonDecode(response);
    }

    if (response is! Map) {
      throw const FormatException(
        'Invalid server response',
      );
    }

    return Map<String, dynamic>.from(response);
  }

  bool _isSuccess(Map<String, dynamic> data) {
    return data['status'] == true ||
        data['status'] == 1 ||
        data['status'] == '1' ||
        data['status'] == 'true';
  }

  String _message(
    Map<String, dynamic> data,
    String fallback,
  ) {
    final message =
        data['message']?.toString().trim() ?? '';

    return message.isEmpty ? fallback : message;
  }

  // ============================================================
  // PARSE RESULT ARRAY
  // ============================================================

  List<Map<String, dynamic>> _rows(
    Map<String, dynamic> data,
  ) {
    if (!_isSuccess(data)) {
      throw Exception(
        _message(
          data,
          'Unable to load records',
        ),
      );
    }

    final result = data['result'];

    if (result is! List) {
      throw const FormatException(
        'Invalid result format',
      );
    }

    return result.map((item) {
      if (item is! Map) {
        throw const FormatException(
          'Invalid record format',
        );
      }

      return Map<String, dynamic>.from(item);
    }).toList();
  }

  // ============================================================
  // IMAGE / PDF CONTENT TYPE
  // ============================================================

  MediaType _getContentType(String fileName) {
    final extension =
        fileName.split('.').last.toLowerCase();

    switch (extension) {
      case 'pdf':
        return MediaType('application', 'pdf');

      case 'jpg':
      case 'jpeg':
        return MediaType('image', 'jpeg');

      case 'png':
        return MediaType('image', 'png');

      case 'webp':
        return MediaType('image', 'webp');

      case 'heic':
        return MediaType('image', 'heic');

      case 'heif':
        return MediaType('image', 'heif');

      default:
        return MediaType(
          'application',
          'octet-stream',
        );
    }
  }

  MultipartFile _createMultipartFile(
    ExpenseAttachmentEntity attachment,
  ) {
    return MultipartFile.fromBytes(
      attachment.bytes,
      filename: attachment.fileName,
      contentType: _getContentType(
        attachment.fileName,
      ),
    );
  }

  // ============================================================
  // 1. GET EXPENSE CATEGORIES
  // ============================================================

  @override
  Future<List<ExpenseCategoryModel>>
      getExpenseCategories() async {
    final response = await dioClient.client.post(
      ApiClient.getRunningExpenseCategoryParameters,
    );

    final data = _parseResponse(response.data);

    final categories =
        <String, ExpenseCategoryModel>{};

    for (final row in _rows(data)) {
      final category =
          ExpenseCategoryModel.fromJson(row);

      if (category.expenseId.isNotEmpty &&
          category.expenseName.isNotEmpty) {
        categories[category.expenseId] =
            category;
      }
    }

    return categories.values.toList();
  }

  // ============================================================
  // 2. GET RUNNING EXPENSE LIST
  // ============================================================

  @override
  Future<List<RunningExpenseListModel>>
      getRunningExpenseList({
    required RunningExpenseQuery query,
    required int startLimit,
  }) async {
    final params = query.toPostParameters(
      startLimit: startLimit,
    );

    final response = await dioClient.client.post(
      ApiClient.getMyEmployeeExpenseCategoryList,

      data: params,

      options: Options(
        contentType:
            Headers.formUrlEncodedContentType,
      ),
    );

    final data = _parseResponse(response.data);

    final rows = _rows(data);

    return rows.map(
      (item) => RunningExpenseListModel.fromJson(
        item,
      ),
    ).toList();
  }

  // ============================================================
  // 3. ADD RUNNING EXPENSE
  // ============================================================

  @override
  Future<String> submitRunningExpense(
    RunningExpenseEntity expense,
  ) async {
    final formData = FormData.fromMap({
      'user_id': expense.userId,

      'expenses_date': DateFormat('yyyy-MM-dd')
          .format(expense.expenseDateTime),

      'category_id': expense.expenseId,

      'amount': expense.amount,

      'remark': expense.remark,

      // LOCATION

      'latitude': expense.lat.toString(),

      'longitude': expense.long.toString(),

      'geo_address': expense.geoaddress,

      // SELFIE

      'fldSelfie': _createMultipartFile(
        expense.selfie,
      ),

      // IMAGE OR PDF BILL

      'fldBillAttachment': _createMultipartFile(
        expense.bill,
      ),
    });

    if (kDebugMode) {
      debugPrint('[RunningExpense] POST ${ApiClient.addExpenseCategoryDetails}');
      for (final field in formData.fields) {
        debugPrint('[RunningExpense] ${field.key} = ${jsonEncode(field.value)}');
      }
      for (final entry in formData.files) {
        final file = entry.value;
        debugPrint(
          '[RunningExpense] ${entry.key} = ${file.filename} '
          '(${file.contentType}, ${file.length} bytes)',
        );
      }
    }

    final response = await dioClient.client.post(
      ApiClient.addExpenseCategoryDetails,

      data: formData,

      options: Options(
        contentType:
            Headers.multipartFormDataContentType,

        sendTimeout: const Duration(seconds: 60),

        receiveTimeout: const Duration(seconds: 60),
      ),
    );

    final data = _parseResponse(response.data);

    if (!_isSuccess(data)) {
      throw Exception(
        _message(
          data,
          'Unable to add running expense',
        ),
      );
    }

    return _message(
      data,
      'Running expense added successfully',
    );
  }

  // ============================================================
  // 4. NEW: APPROVE / REJECT EXPENSE
  // ============================================================


@override
Future<String> updateExpenseStatus({
  required String userId,
  required String expenseId,
  required String expenseStatus,
}) async {
  try {
    final params = {
      'userId': userId.trim(),
      'expense_id': expenseId.trim(),
      'expenseStatus': expenseStatus.trim(),
    };

    // PRINT REQUEST PARAMETERS

    debugPrint('========== UPDATE EXPENSE ==========');

    debugPrint('User ID: $userId');
    debugPrint('Expense ID: $expenseId');
    debugPrint('Expense Status: $expenseStatus');

    debugPrint('POST PARAMETERS: $params');

    if ((int.tryParse(expenseId.trim()) ?? 0) <= 0) {
      throw Exception('Expense record ID is missing');
    }

    if ((int.tryParse(userId.trim()) ?? 0) <= 0) {
      throw Exception('Invalid login user ID');
    }

    if (expenseStatus != '1' && expenseStatus != '2') {
      throw Exception('Invalid expense status');
    }

    final response = await dioClient.client.post(
      ApiClient.updateExpenseCategory,

      data: params,

      options: Options(
        contentType: Headers.formUrlEncodedContentType,

        sendTimeout: const Duration(seconds: 30),

        receiveTimeout: const Duration(seconds: 30),
      ),
    );

    // PRINT SERVER RESPONSE

    debugPrint('API URL: ${response.requestOptions.uri}');

    debugPrint('STATUS CODE: ${response.statusCode}');

    debugPrint('RESPONSE: ${response.data}');

    final data = _parseResponse(response.data);

    if (!_isSuccess(data)) {
      throw Exception(
        _message(
          data,
          'Unable to update expense status',
        ),
      );
    }

    return _message(
      data,
      'Expense status updated successfully',
    );

  } on DioException catch (e) {

    debugPrint('========== UPDATE API ERROR ==========');

    debugPrint('URL: ${e.requestOptions.uri}');
    debugPrint('ERROR TYPE: ${e.type}');
    debugPrint('ERROR MESSAGE: ${e.message}');
    debugPrint('REQUEST: ${e.requestOptions.data}');
    debugPrint('RESPONSE: ${e.response?.data}');
    debugPrint('HTTP STATUS: ${e.response?.statusCode}');

    rethrow;

  } catch (e) {
    debugPrint('UPDATE EXPENSE ERROR: $e');
    rethrow;
  }
}


}
