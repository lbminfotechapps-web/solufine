import 'dart:typed_data';

class ExpenseAttachmentEntity {
  final String fileName;
  final Uint8List bytes;

  const ExpenseAttachmentEntity({
    required this.fileName,
    required this.bytes,
  });
}

class RunningExpenseEntity {
  final String userId;
  final String expenseId;
  final String amount;
  final DateTime expenseDateTime;
  final String remark;

  final double lat;
  final double long;
  final String geoaddress;

  final ExpenseAttachmentEntity selfie;
  final ExpenseAttachmentEntity bill;

  const RunningExpenseEntity({
    required this.userId,
    required this.expenseId,
    required this.amount,
    required this.expenseDateTime,
    required this.remark,
    required this.lat,
    required this.long,
    required this.geoaddress,
    required this.selfie,
    required this.bill,
  });
}