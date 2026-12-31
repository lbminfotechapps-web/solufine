class EmployeeActivityRecentSearch {
  final String employeeId;
  final String employeeName;
  final String activityDate;

  const EmployeeActivityRecentSearch({
    required this.employeeId,
    required this.employeeName,
    required this.activityDate,
  });

  factory EmployeeActivityRecentSearch.fromJson(
    Map<String, dynamic> json,
  ) {
    return EmployeeActivityRecentSearch(
      employeeId: json['employeeId']?.toString() ?? '',
      employeeName: json['employeeName']?.toString() ?? '',
      activityDate: json['activityDate']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'employeeId': employeeId,
      'employeeName': employeeName,
      'activityDate': activityDate,
    };
  }

  bool isSameSearch(EmployeeActivityRecentSearch other) {
    return employeeId == other.employeeId &&
        activityDate == other.activityDate;
  }
}