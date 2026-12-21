import 'package:equatable/equatable.dart';

enum RunningExpenseStatus {
  pending,
  pendingTeamLeader,
  pendingAdmin,
  approved,
  cancelled,
  rejected,
  unknown,
}

class RunningExpenseListEntity extends Equatable {
  final String expenseId;
  final String employeeId;

  final String categoryId;
  final String categoryName;

  final double amount;
  final DateTime? expenseDateTime;

  final String selfieUrl;
  final String billUrl;

  final String statusCode;
  final String statusLabel;

  final RunningExpenseStatus status;

  final String createdBy;
  final String updatedBy;
  final String expenseBy;
  final String updatedByName;

  final String remark;
  final String reportingStatusName;
  final String adminStatusName;

  // NEW: REPORTING PERMISSION

  final String reportingStatus;

  // LOCATION DETAILS

  final double latitude;
  final double longitude;
  final String geoAddress;

  const RunningExpenseListEntity({
    required this.expenseId,
    required this.employeeId,
    required this.categoryId,
    required this.categoryName,
    required this.amount,
    required this.expenseDateTime,
    required this.selfieUrl,
    required this.billUrl,
    required this.statusCode,
    required this.statusLabel,
    required this.status,
    required this.createdBy,
    required this.updatedBy,
    required this.expenseBy,
    required this.updatedByName,
    this.remark = '',
    this.reportingStatusName = '',
    this.adminStatusName = '',

    this.reportingStatus = '0',

    this.latitude = 0,
    this.longitude = 0,
    this.geoAddress = '',
  });

  // ============================================================
  // STATUS
  // ============================================================

  bool get isPending =>
      status == RunningExpenseStatus.pending ||
      status == RunningExpenseStatus.pendingTeamLeader ||
      status == RunningExpenseStatus.pendingAdmin;

  bool get isApproved =>
      status == RunningExpenseStatus.approved;

  bool get isCancelled =>
      status == RunningExpenseStatus.cancelled;

  bool get isRejected =>
      status == RunningExpenseStatus.rejected;

  // ============================================================
  // REPORTING PERMISSION
  // ============================================================

  bool get hasReportingPermission =>
      reportingStatus.trim() == '1';

  // APPROVE AND REJECT BUTTON VISIBILITY

  bool get canReview =>
      hasReportingPermission &&
      statusCode.trim() == '0' &&
      isPending;

  // VALID EXPENSE RECORD ID

  bool get hasValidExpenseId =>
      (int.tryParse(expenseId.trim()) ?? 0) > 0;

  // ============================================================
  // ATTACHMENTS
  // ============================================================

  bool get hasSelfie => selfieUrl.trim().isNotEmpty;

  bool get hasBill => billUrl.trim().isNotEmpty;

  bool get isPdfBill =>
      Uri.tryParse(billUrl.trim())
          ?.path
          .toLowerCase()
          .endsWith('.pdf') ??
      false;

  int get attachmentCount =>
      (hasSelfie ? 1 : 0) +
      (hasBill ? 1 : 0);

  // ============================================================
  // LOCATION
  // ============================================================

  bool get hasLocation =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude.abs() <= 90 &&
      longitude.abs() <= 180 &&
      (latitude != 0 || longitude != 0);

  // ============================================================
  // STATUS NAME
  // ============================================================

  String get statusName {
    if (statusLabel.trim().isNotEmpty) {
      return statusLabel;
    }

    switch (status) {
      case RunningExpenseStatus.pending:
        return 'Pending';

      case RunningExpenseStatus.pendingTeamLeader:
        return 'Pending Team Leader';

      case RunningExpenseStatus.pendingAdmin:
        return 'Pending Admin';

      case RunningExpenseStatus.approved:
        return 'Approved';

      case RunningExpenseStatus.cancelled:
        return 'Cancelled';

      case RunningExpenseStatus.rejected:
        return 'Rejected';

      case RunningExpenseStatus.unknown:
        return 'Unknown';
    }
  }

  @override
  List<Object?> get props => [
    expenseId,
    employeeId,
    categoryId,
    categoryName,
    amount,
    expenseDateTime,
    selfieUrl,
    billUrl,
    statusCode,
    statusLabel,
    status,
    createdBy,
    updatedBy,
    expenseBy,
    updatedByName,
    remark,
    reportingStatusName,
    adminStatusName,
    reportingStatus,
    latitude,
    longitude,
    geoAddress,
  ];
}
