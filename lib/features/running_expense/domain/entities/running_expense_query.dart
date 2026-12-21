import 'package:equatable/equatable.dart';

class RunningExpenseQuery extends Equatable {
  final String userId;
  final String fromDate;
  final String toDate;
  final String categoryId;
  final String status;
  final String searchText;

  const RunningExpenseQuery({
    required this.userId,
    this.fromDate = '',
    this.toDate = '',
    this.categoryId = '',
    this.status = '',
    this.searchText = '',
  });

  Map<String, dynamic> toPostParameters({
    required int startLimit,
  }) {
    return {
      'userId': userId,
      'fromDate': fromDate,
      'toDate': toDate,
      'category_id': categoryId,
      'status': status,
      'searchText': searchText,
      'startLimit': startLimit.toString(),
    };
  }

  @override
  List<Object?> get props => [
        userId,
        fromDate,
        toDate,
        categoryId,
        status,
        searchText,
      ];
}