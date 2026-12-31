class EmployeeReportRecentSearch {
  final String employeeId;
  final String employeeName;
  final String fromDate;
  final String toDate;

  const EmployeeReportRecentSearch({
    required this.employeeId,
    required this.employeeName,
    required this.fromDate,
    required this.toDate,
  });

  Map<String, dynamic> toJson() {
    return {
      'employeeId': employeeId,
      'employeeName': employeeName,
      'fromDate': fromDate,
      'toDate': toDate,
    };
  }

  factory EmployeeReportRecentSearch.fromJson(
    Map<String, dynamic> json,
  ) {
    return EmployeeReportRecentSearch(
      employeeId: json['employeeId']?.toString() ?? '',
      employeeName: json['employeeName']?.toString() ?? '',
      fromDate: json['fromDate']?.toString() ?? '',
      toDate: json['toDate']?.toString() ?? '',
    );
  }

  String get displayName {
    return employeeName.trim().isEmpty
        ? 'All Employees'
        : employeeName;
  }

  bool isSameSearch(EmployeeReportRecentSearch other) {
    final sameEmployee =
        employeeId.isNotEmpty || other.employeeId.isNotEmpty
            ? employeeId == other.employeeId
            : employeeName.trim().toLowerCase() ==
                other.employeeName.trim().toLowerCase();

    return sameEmployee &&
        fromDate == other.fromDate &&
        toDate == other.toDate;
  }
}