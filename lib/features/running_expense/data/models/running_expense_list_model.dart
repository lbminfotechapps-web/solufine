import 'package:intl/intl.dart';

import '../../domain/entities/running_expense_list_entity.dart';

class RunningExpenseListModel
    extends RunningExpenseListEntity {

  const RunningExpenseListModel({
    required super.expenseId,
    required super.employeeId,
    required super.categoryId,
    required super.categoryName,
    required super.amount,
    required super.expenseDateTime,
    required super.selfieUrl,
    required super.billUrl,
    required super.statusCode,
    required super.statusLabel,
    required super.status,
    required super.createdBy,
    required super.updatedBy,
    required super.expenseBy,
    required super.updatedByName,

    super.remark,
    super.reportingStatusName,
    super.adminStatusName,

    super.reportingStatus,

    super.latitude,
    super.longitude,
    super.geoAddress,
  });

  // ============================================================
  // FROM JSON
  // ============================================================

  factory RunningExpenseListModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final statusCode = _string(
      json['fld_status'],
    );

    final statusLabel = _string(
      json['fld_status_name'],
    );

    final categoryName = _string(
      json['fld_exp_name'],
    );

    return RunningExpenseListModel(

      // UNIQUE EXPENSE RECORD ID

      expenseId: _string(
        json['fld_expense_category_id'],
      ),

      employeeId: _string(
        json['fld_emp_id'],
      ),

      // CATEGORY ID

      categoryId: _string(
        json['fld_exp_id'],
      ),

      categoryName: categoryName.isEmpty
          ? 'Uncategorized'
          : categoryName,

      amount: _double(
        json['fld_amount'],
      ),

      expenseDateTime: _parseDate(
        _string(json['fld_expense_date']),
      ),

      // ATTACHMENTS

      selfieUrl: _string(
        json['fld_selfie'],
      ),

      billUrl: _string(
        json['fld_bill_attachment'],
      ),

      // STATUS

      statusCode: statusCode,

      statusLabel: statusLabel,

      status: _parseStatus(
        statusCode,
        statusLabel,
      ),

      createdBy: _string(
        json['fld_created_by'],
      ),

      updatedBy: _string(
        json['fld_updated_by'],
      ),

      expenseBy: _string(
        json['fld_expense_by'],
      ),

      updatedByName: _string(
        json['fld_updated_by_name'],
      ),

      remark: _string(
        json['fld_remark'],
      ),
      reportingStatusName: _string(json['reporting_status_name']),
      adminStatusName: _string(json['admin_status_name']),

      // NEW: REPORTING STATUS

      reportingStatus: _string(
        json['reporting_status'],
        fallback: '0',
      ),

      // LOCATION

      latitude: _double(
        json['fld_latitude'],
      ),

      longitude: _double(
        json['fld_longitude'],
      ),

      geoAddress: _string(
        json['fld_geo_address'],
      ),
    );
  }

  // ============================================================
  // STRING PARSER
  // ============================================================

  static String _string(
    dynamic value, {
    String fallback = '',
  }) {
    final text = value?.toString().trim() ?? '';

    if (text.isEmpty ||
        text.toLowerCase() == 'null') {
      return fallback;
    }

    return text;
  }

  // ============================================================
  // DOUBLE PARSER
  // ============================================================

  static double _double(dynamic value) {
    final result = double.tryParse(
      _string(value),
    );

    if (result == null || !result.isFinite) {
      return 0;
    }

    return result;
  }

  // ============================================================
  // DATE PARSER
  // ============================================================

  static DateTime? _parseDate(String value) {
    if (value.isEmpty) return null;

    try {
      return DateFormat('dd/MM/yyyy')
          .parseStrict(value);

    } catch (_) {
      return DateTime.tryParse(value);
    }
  }

  // ============================================================
  // STATUS PARSER
  // ============================================================

  static RunningExpenseStatus _parseStatus(
    String statusCode,
    String statusLabel,
  ) {
    final label =
        statusLabel.trim().toLowerCase();

    // Preserve explicit cancellation status if the backend
    // still supports cancelled expenses separately.

    if (label == 'cancelled' ||
        label == 'canceled') {
      return RunningExpenseStatus.cancelled;
    }

    switch (statusCode.trim()) {
      case '0':
        if (label == 'pending team leader') {
          return RunningExpenseStatus.pendingTeamLeader;
        }

        if (label == 'pending admin') {
          return RunningExpenseStatus.pendingAdmin;
        }

        return RunningExpenseStatus.pending;

      case '1':
        return RunningExpenseStatus.approved;

      case '2':
        return RunningExpenseStatus.rejected;
    }

    switch (label) {
      case 'pending':
        return RunningExpenseStatus.pending;

      case 'pending team leader':
        return RunningExpenseStatus.pendingTeamLeader;

      case 'pending admin':
        return RunningExpenseStatus.pendingAdmin;

      case 'approved':
        return RunningExpenseStatus.approved;

      case 'rejected':
        return RunningExpenseStatus.rejected;

      default:
        return RunningExpenseStatus.unknown;
    }
  }
}
