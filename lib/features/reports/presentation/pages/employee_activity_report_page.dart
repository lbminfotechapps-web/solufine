import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:solufine/core/theme/typography/app_text_styles.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:solufine/core/router/app_router.dart';
import 'package:solufine/core/secure_storage/secure_storage.dart';
import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';

import 'package:solufine/features/reports/domain/entities/assign_employee.dart';
import 'package:solufine/features/reports/domain/entities/employee_activity.dart';
import 'package:solufine/features/reports/presentation/pages/recent_search_for_empactivity_report_model.dart';

import '../bloc/employee_activity_bloc.dart';
import '../bloc/employee_activity_event.dart';
import '../bloc/employee_activity_state.dart';

import '../bloc/employee_output_bloc.dart';
import '../bloc/employee_output_event.dart';
import '../bloc/employee_output_state.dart';

import '../widgets/activity_summary_card.dart';
import '../widgets/activity_timeline_item.dart';

class EmployeeActivityReportPage extends StatefulWidget {
  final String userId;

  const EmployeeActivityReportPage({super.key, required this.userId});

  @override
  State<EmployeeActivityReportPage> createState() =>
      _EmployeeActivityReportPageState();
}

class _EmployeeActivityReportPageState
    extends State<EmployeeActivityReportPage> {

  

  // ============================================================
  // DATE
  // ============================================================

  DateTime _selectedDate = DateTime.now();

  // ============================================================
  // FILTER
  // ============================================================

  bool _filterExpanded = false;

  // ============================================================
  // LOGIN EMPLOYEE
  // ============================================================

  String _loginEmployeeId = '';
  String _loginEmployeeName = '';

  bool _loginEmployeeLoaded = false;

  // ============================================================
  // SELECTED EMPLOYEE
  // ============================================================

  String _selectedEmployeeId = '';
  String _selectedEmployeeName = '';

  final TextEditingController _employeeController = TextEditingController();

  final FocusNode _employeeFocusNode = FocusNode();

  Timer? _employeeSearchTimer;

  bool _showEmployeeList = false;



// ============================================================
// RECENT SEARCHES
// ============================================================

List<EmployeeActivityRecentSearch> _recentSearches = [];

static const int _maxRecentSearches = 10;

String get _recentSearchKey =>
    'employee_activity_recent_searches_$_loginEmployeeId';

late final Future<void> _historyReady;

Future<void> _historyWrite = Future<void>.value();

bool get _canShowHistoryForEmployee {
  final text = _employeeController.text.trim();
  return text.isEmpty ||
      (_selectedEmployeeId.isNotEmpty && text == _selectedEmployeeName.trim());
}

bool get _showRecentSearches =>
    _filterExpanded &&
    _employeeFocusNode.hasFocus &&
    _canShowHistoryForEmployee &&
    _recentSearches.isNotEmpty;




  // ============================================================
  // INIT
  // ============================================================

  // @override
  // void initState() {
  //   super.initState();

  //   WidgetsBinding.instance.addPostFrameCallback((_) {
  //     if (!mounted) return;

  //     _loadLoginEmployee();
  //   });
  // }




  // ============================================================
// INIT
// ============================================================

@override
void initState() {
  super.initState();

  // Listen for employee field focus.
  _employeeFocusNode.addListener(
    _onEmployeeSearchFocusChanged,
  );

  // Load login employee first, then recent searches.
  _historyReady = _initializeEmployeeAndHistory();
}

Future<void> _initializeEmployeeAndHistory() async {
  // Wait until the first frame is completed.
  await WidgetsBinding.instance.endOfFrame;

  if (!mounted) return;

  await _loadLoginEmployee();

  if (!mounted) return;

  await _loadRecentSearches();
}

  // ============================================================
  // DISPOSE
  // ============================================================

  // @override
  // void dispose() {
  //   _employeeSearchTimer?.cancel();
  //   _employeeController.dispose();
  //   _employeeFocusNode.dispose();

  //   super.dispose();
  // }


  // ============================================================
// DISPOSE
// ============================================================

@override
void dispose() {
  _employeeSearchTimer?.cancel();

  _employeeFocusNode.removeListener(
    _onEmployeeSearchFocusChanged,
  );

  _employeeController.dispose();

  _employeeFocusNode.dispose();

  super.dispose();
}




// ============================================================
// EMPLOYEE SEARCH FOCUS
// ============================================================

void _onEmployeeSearchFocusChanged() {
  if (!mounted) return;

  if (!_employeeFocusNode.hasFocus) {
    _employeeSearchTimer?.cancel();
  }

  setState(() {
    if (!_employeeFocusNode.hasFocus) {
      _showEmployeeList = false;
    }
  });
}


// ============================================================
// LOAD RECENT SEARCHES
// ============================================================

Future<void> _loadRecentSearches() async {
  if (_loginEmployeeId.isEmpty ||
      _loginEmployeeId == '0') {
    return;
  }

  try {
    final prefs = await SharedPreferences.getInstance();

    final savedList =
        prefs.getStringList(_recentSearchKey) ?? [];

    final List<EmployeeActivityRecentSearch> searches = [];

    for (final item in savedList) {
      try {
        final decoded = jsonDecode(item);

        if (decoded is! Map) continue;

        final search =
            EmployeeActivityRecentSearch.fromJson(
          Map<String, dynamic>.from(decoded),
        );

        final date = DateFormat('dd-MM-yyyy')
            .parseStrict(search.activityDate);

        if (date.isBefore(DateTime(2020)) ||
            date.isAfter(DateTime(2100))) {
          continue;
        }

        if (search.employeeName.trim().isEmpty) {
          continue;
        }

        if (searches.any(
          (item) => item.isSameSearch(search),
        )) {
          continue;
        }

        searches.add(search);

      } catch (error) {
        debugPrint(
          'INVALID ACTIVITY RECENT SEARCH: $error',
        );
      }
    }

    if (!mounted) return;

    setState(() {
      _recentSearches = searches
          .take(_maxRecentSearches)
          .toList();
    });

    debugPrint(
      'ACTIVITY RECENT SEARCHES LOADED: '
      '${_recentSearches.length}',
    );

  } catch (error) {
    debugPrint(
      'LOAD ACTIVITY RECENT SEARCH ERROR: $error',
    );
  }
}


// ============================================================
// SAVE RECENT SEARCHES
// ============================================================

Future<void> _saveRecentSearches() {
  if (_loginEmployeeId.isEmpty ||
      _loginEmployeeId == '0') {
    return Future<void>.value();
  }

  final String key = _recentSearchKey;

  final List<String> data = _recentSearches
      .map((item) => jsonEncode(item.toJson()))
      .toList();

  // Save sequentially to prevent overlapping writes.
  _historyWrite = _historyWrite.then((_) async {
    try {
      final prefs =
          await SharedPreferences.getInstance();

      final saved = await prefs.setStringList(
        key,
        data,
      );

      if (!saved) {
        debugPrint(
          'ACTIVITY RECENT SEARCH SAVE FAILED',
        );
      }

    } catch (error) {
      debugPrint(
        'SAVE ACTIVITY RECENT SEARCH ERROR: $error',
      );
    }
  });

  return _historyWrite;
}


// ============================================================
// ADD RECENT SEARCH
// ============================================================

Future<void> _addRecentSearch(
  EmployeeActivityRecentSearch search,
) async {
  await _historyReady;

  if (!mounted ||
      _loginEmployeeId.isEmpty ||
      _loginEmployeeId == '0') {
    return;
  }

  setState(() {
    // Remove duplicate employee and date.
    _recentSearches.removeWhere(
      (item) => item.isSameSearch(search),
    );

    // Add latest search at first position.
    _recentSearches.insert(0, search);

    // Keep maximum 10 searches.
    _recentSearches = _recentSearches
        .take(_maxRecentSearches)
        .toList();
  });

  await _saveRecentSearches();

  debugPrint(
    'ACTIVITY RECENT SEARCH ADDED: '
    '${search.employeeName} | '
    '${search.activityDate}',
  );
}

// ============================================================
// DELETE RECENT SEARCH
// ============================================================

Future<void> _deleteRecentSearch(
  EmployeeActivityRecentSearch search,
) async {
  await _historyReady;

  if (!mounted) return;

  setState(() {
    _recentSearches.removeWhere(
      (item) => item.isSameSearch(search),
    );
  });

  await _saveRecentSearches();

  if (!mounted) return;

  // Restore normal suggestions if history becomes empty.
  if (_recentSearches.isEmpty &&
      _employeeFocusNode.hasFocus &&
      _canShowHistoryForEmployee) {
    setState(() {
      _showEmployeeList = true;
    });

    _loadEmployees(search: '');
  }
}


// ============================================================
// CLEAR ALL RECENT SEARCHES
// ============================================================

Future<void> _clearRecentSearches() async {
  await _historyReady;

  if (!mounted) return;

  setState(() {
    _recentSearches.clear();
  });

  await _saveRecentSearches();

  if (!mounted) return;

  if (_employeeFocusNode.hasFocus &&
      _canShowHistoryForEmployee) {
    setState(() {
      _showEmployeeList = true;
    });

    _loadEmployees(search: '');
  }

  debugPrint(
    'ALL ACTIVITY RECENT SEARCHES CLEARED',
  );
}


// ============================================================
// SELECT RECENT SEARCH
// ============================================================

void _selectRecentSearch(
  EmployeeActivityRecentSearch search,
) {
  if (!mounted) return;

  _employeeSearchTimer?.cancel();

  DateTime selectedDate;

  try {
    selectedDate = DateFormat('dd-MM-yyyy')
        .parseStrict(search.activityDate);

    if (selectedDate.isBefore(DateTime(2020)) ||
        selectedDate.isAfter(DateTime(2100))) {
      return;
    }

  } catch (error) {
    debugPrint('INVALID RECENT SEARCH DATE: $error');
    return;
  }

  FocusScope.of(context).unfocus();

  final String employeeText = search.employeeId.isEmpty
      ? ''
      : search.employeeName;

  setState(() {
    _selectedEmployeeId = search.employeeId;

    _selectedEmployeeName = search.employeeId.isEmpty
        ? 'All Employees'
        : search.employeeName;

    _employeeController.value = TextEditingValue(
      text: employeeText,
      selection: TextSelection.collapsed(
        offset: employeeText.length,
      ),
    );

    _selectedDate = selectedDate;

    _showEmployeeList = false;
  });

  // Automatically search report and update history.
  _searchReport();
}

  // ============================================================
  // LOAD LOGIN EMPLOYEE
  // ============================================================

  Future<void> _loadLoginEmployee() async {
    try {
      final userData = await SecureStorage.instance.getUserData();

      if (!mounted) return;

      final String storageUserId =
          userData?['user_id']?.toString().trim() ?? '';

      final String storageUserName =
          userData?['user_name']?.toString().trim() ?? '';

      // Route ID gets priority.
      final String loginId = widget.userId.trim().isNotEmpty
          ? widget.userId.trim()
          : storageUserId;

      final String loginName = storageUserName.isNotEmpty
          ? storageUserName
          : 'Logged-in Employee';

      setState(() {
        _loginEmployeeId = loginId;

        _loginEmployeeName = loginName;

        // ----------------------------------------
        // DEFAULT EMPLOYEE = LOGIN EMPLOYEE
        // ----------------------------------------

        _selectedEmployeeId = loginId;

        _selectedEmployeeName = loginName;

        _employeeController.text = loginName;

        _loginEmployeeLoaded = true;
      });

      debugPrint('==========================================');
      debugPrint('LOGIN EMPLOYEE');
      debugPrint('ID   : $_loginEmployeeId');
      debugPrint('NAME : $_loginEmployeeName');
      debugPrint('==========================================');

      _fetchActivities();
    } catch (e) {
      debugPrint('LOGIN EMPLOYEE ERROR => $e');

      if (!mounted) return;

      setState(() {
        _loginEmployeeId = widget.userId.trim();

        _loginEmployeeName = 'Logged-in Employee';

        _selectedEmployeeId = _loginEmployeeId;

        _selectedEmployeeName = _loginEmployeeName;

        _employeeController.text = _loginEmployeeName;

        _loginEmployeeLoaded = true;
      });

      _fetchActivities();
    }
  }

  // ============================================================
  // FETCH ACTIVITY
  // ============================================================

  void _fetchActivities() {
    if (!mounted) return;

    final String searchDate = DateFormat('yyyy-MM-dd').format(_selectedDate);

    debugPrint('==========================================');
    debugPrint('EMPLOYEE ACTIVITY REQUEST');
    debugPrint('LOGIN USER ID    : ${widget.userId}');
    debugPrint('EMPLOYEE USER ID : $_selectedEmployeeId');
    debugPrint('EMPLOYEE NAME    : $_selectedEmployeeName');
    debugPrint('DATE             : $searchDate');
    debugPrint('==========================================');

    context.read<EmployeeActivityBloc>().add(
      GetEmployeeActivityEvent(
        // Selected employee ID.
        //
        // Empty = all employees.
        userId: _selectedEmployeeId,

        searchDate: searchDate,

        // Login/current user.
        logUserId: widget.userId,
      ),
    );
  }

  // ============================================================
  // OPEN / CLOSE FILTER
  // ============================================================

  // void _toggleFilter() {
  //   FocusScope.of(context).unfocus();

  //   setState(() {
  //     _filterExpanded = !_filterExpanded;

  //     if (!_filterExpanded) {
  //       _showEmployeeList = false;
  //     }
  //   });
  // }


  // ============================================================
// OPEN / CLOSE FILTER
// ============================================================

void _toggleFilter() {
  if (!mounted) return;

  _employeeSearchTimer?.cancel();

  FocusScope.of(context).unfocus();

  setState(() {
    _filterExpanded = !_filterExpanded;

    _showEmployeeList = false;
  });

  if (!_filterExpanded) {
    context.read<EmployeeOutputBloc>().add(
      const ClearEmployeeSuggestionsEvent(),
    );
  }
}

  // ============================================================
  // LOAD EMPLOYEE
  // ============================================================

  void _loadEmployees({String? search}) {
    if (!mounted) return;

    final String value = search ?? _employeeController.text.trim();

    context.read<EmployeeOutputBloc>().add(
      SearchEmployeesEvent(logUserId: widget.userId, search: value),
    );
  }

  // // ============================================================
  // // EMPLOYEE FIELD TAP
  // // ============================================================

  // void _onEmployeeFieldTap() {
  //   setState(() {
  //     _showEmployeeList = true;
  //   });

  //   _loadEmployees();
  // }


// ============================================================
// EMPLOYEE FIELD TAP
// ============================================================

void _onEmployeeFieldTap() {
  if (!mounted) return;

  _employeeSearchTimer?.cancel();

  if (_canShowHistoryForEmployee &&
      _recentSearches.isNotEmpty) {
    setState(() {
      _showEmployeeList = false;
    });

    context.read<EmployeeOutputBloc>().add(
      const ClearEmployeeSuggestionsEvent(),
    );

    return;
  }

  setState(() {
    _showEmployeeList = true;
  });

  _loadEmployees();
}


  // ============================================================
  // EMPLOYEE SEARCH
  // ============================================================

  // void _searchEmployee(String value) {
  //   _employeeSearchTimer?.cancel();

  //   final String search = value.trim();

  //   // User started manually changing employee.
  //   if (_selectedEmployeeId.isNotEmpty && search != _selectedEmployeeName) {
  //     setState(() {
  //       _selectedEmployeeId = '';

  //       _selectedEmployeeName = '';

  //       _showEmployeeList = true;
  //     });
  //   } else {
  //     setState(() {
  //       _showEmployeeList = true;
  //     });
  //   }

  //   // Empty field can represent All Employees.
  //   if (search.isEmpty) {
  //     _selectedEmployeeId = '';

  //     _selectedEmployeeName = 'All Employees';

  //     _loadEmployees(search: '');

  //     return;
  //   }

  //   _employeeSearchTimer = Timer(const Duration(milliseconds: 400), () {
  //     if (!mounted) return;

  //     _loadEmployees(search: search);
  //   });
  // }


// ============================================================
// EMPLOYEE SEARCH
// ============================================================

void _searchEmployee(String value) {
  if (!mounted) return;

  _employeeSearchTimer?.cancel();

  final String search = value.trim();

  // ==========================================================
  // EMPTY SEARCH
  // ==========================================================

  if (search.isEmpty) {
    setState(() {
      _selectedEmployeeId = '';

      _selectedEmployeeName = 'All Employees';

      _showEmployeeList = _recentSearches.isEmpty;
    });

    context.read<EmployeeOutputBloc>().add(
      const ClearEmployeeSuggestionsEvent(),
    );

    // No recent searches: load employee suggestions.
    if (_recentSearches.isEmpty) {
      _loadEmployees(search: '');
    }

    return;
  }

  // ==========================================================
  // MANUAL EMPLOYEE SEARCH
  // ==========================================================

  setState(() {
    if (search != _selectedEmployeeName ||
        _selectedEmployeeId.isEmpty) {
      _selectedEmployeeId = '';

      _selectedEmployeeName = '';
    }

    _showEmployeeList = true;
  });

  // ==========================================================
  // DEBOUNCE API
  // ==========================================================

  _employeeSearchTimer = Timer(
    const Duration(milliseconds: 400),
    () {
      if (!mounted ||
          !_employeeFocusNode.hasFocus ||
          _employeeController.text.trim() != search) {
        return;
      }

      _loadEmployees(search: search);
    },
  );
}




  // ============================================================
  // SELECT EMPLOYEE
  // ============================================================

  // void _selectEmployee(AssignEmployee employee) {
  //   final String id = employee.fldId.toString().trim();

  //   final String name = employee.fldAdmName.trim();

  //   if (id.isEmpty ||
  //       name.isEmpty ||
  //       id.toLowerCase() == 'null' ||
  //       name.toLowerCase() == 'null') {
  //     return;
  //   }

  //   setState(() {
  //     _selectedEmployeeId = id;

  //     _selectedEmployeeName = name;

  //     _employeeController.text = name;

  //     _employeeController.selection = TextSelection.collapsed(
  //       offset: name.length,
  //     );

  //     _showEmployeeList = false;
  //   });

  //   context.read<EmployeeOutputBloc>().add(
  //     const ClearEmployeeSuggestionsEvent(),
  //   );

  //   FocusScope.of(context).unfocus();

  //   debugPrint(
  //     'EMPLOYEE SELECTED => '
  //     'ID=$id | NAME=$name',
  //   );
  // }



// ============================================================
// SELECT EMPLOYEE
// ============================================================

void _selectEmployee(AssignEmployee employee) {
  if (!mounted) return;

  _employeeSearchTimer?.cancel();

  final String id =
      employee.fldId.toString().trim();

  final String name =
      employee.fldAdmName.trim();

  if (id.isEmpty ||
      name.isEmpty ||
      id == '0' ||
      id.toLowerCase() == 'null' ||
      name.toLowerCase() == 'null') {
    return;
  }

  setState(() {
    _selectedEmployeeId = id;

    _selectedEmployeeName = name;

    _employeeController.value = TextEditingValue(
      text: name,
      selection: TextSelection.collapsed(
        offset: name.length,
      ),
    );

    _showEmployeeList = false;
  });

  context.read<EmployeeOutputBloc>().add(
    const ClearEmployeeSuggestionsEvent(),
  );

  FocusScope.of(context).unfocus();

  debugPrint(
    'EMPLOYEE SELECTED => '
    'ID=$id | NAME=$name',
  );
}




  // ============================================================
  // CLEAR EMPLOYEE
  // ============================================================

  // void _clearEmployee() {
  //   _employeeSearchTimer?.cancel();

  //   setState(() {
  //     _employeeController.clear();

  //     _selectedEmployeeId = '';

  //     _selectedEmployeeName = 'All Employees';

  //     _showEmployeeList = true;
  //   });

  //   _loadEmployees(search: '');

  //   _employeeFocusNode.requestFocus();
  // }


  // ============================================================
// CLEAR EMPLOYEE
// ============================================================

void _clearEmployee() {
  if (!mounted) return;

  _employeeSearchTimer?.cancel();

  setState(() {
    _employeeController.clear();

    _selectedEmployeeId = '';

    _selectedEmployeeName = 'All Employees';

    _showEmployeeList = _recentSearches.isEmpty;
  });

  context.read<EmployeeOutputBloc>().add(
    const ClearEmployeeSuggestionsEvent(),
  );

  // Keep search field focused.
  _employeeFocusNode.requestFocus();

  // If history is not available, show employee list.
  if (_recentSearches.isEmpty) {
    _loadEmployees(search: '');
  }
}

  // ============================================================
  // DATE
  // ============================================================

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,

      initialDate: _selectedDate,

      firstDate: DateTime(2020),

      lastDate: DateTime(2100),

      helpText: 'Select Activity Date',

      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(colorScheme: context.appColors),

          child: child!,
        );
      },
    );

   // if (picked == null) return;

      if (!mounted || picked == null) return;

      _employeeSearchTimer?.cancel();

      FocusScope.of(context).unfocus();

    setState(() {
      _selectedDate = picked;

      _showEmployeeList = false;
    });
  }

  String get _displayDate => DateFormat('dd-MM-yyyy').format(_selectedDate);

  String get _dayName => DateFormat('EEEE').format(_selectedDate);

  // ============================================================
  // SEARCH REPORT
  // ============================================================

  // void _searchReport() {
  //   FocusScope.of(context).unfocus();

  //   // User typed a name but did not select
  //   // employee from suggestion.
  //   if (_employeeController.text.trim().isNotEmpty &&
  //       _selectedEmployeeId.isEmpty &&
  //       _selectedEmployeeName != 'All Employees') {
  //     ScaffoldMessenger.of(context).hideCurrentSnackBar();

  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text(
  //           'Please select employee from the list',
  //           style: AppTextStyles.body,
  //         ),
  //         behavior: SnackBarBehavior.floating,
  //       ),
  //     );

  //     return;
  //   }

  //   context.read<EmployeeOutputBloc>().add(
  //     const ClearEmployeeSuggestionsEvent(),
  //   );

  //   setState(() {
  //     _showEmployeeList = false;

  //     _filterExpanded = false;
  //   });

  //   _fetchActivities();
  // }


// ============================================================
// SEARCH REPORT
// ============================================================

void _searchReport() {
  if (!mounted) return;

  _employeeSearchTimer?.cancel();

  FocusScope.of(context).unfocus();

  final String employeeText =
      _employeeController.text.trim();

  // ==========================================================
  // VALIDATE EMPLOYEE
  // ==========================================================

  if (employeeText.isNotEmpty &&
      (_selectedEmployeeId.isEmpty ||
          employeeText != _selectedEmployeeName)) {
    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Please select employee from the list',
          style: AppTextStyles.body,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );

    return;
  }

  // ==========================================================
  // PREPARE EMPLOYEE DETAILS
  // ==========================================================

  final String employeeId = employeeText.isEmpty
      ? ''
      : _selectedEmployeeId;

  final String employeeName = employeeId.isEmpty
      ? 'All Employees'
      : _selectedEmployeeName;

  // ==========================================================
  // CREATE RECENT SEARCH OBJECT
  // ==========================================================

  final recentSearch = EmployeeActivityRecentSearch(
    employeeId: employeeId,

    employeeName: employeeName,

    activityDate: DateFormat('dd-MM-yyyy')
        .format(_selectedDate),
  );

  // ==========================================================
  // CLEAR SUGGESTIONS
  // ==========================================================

  context.read<EmployeeOutputBloc>().add(
    const ClearEmployeeSuggestionsEvent(),
  );

  // ==========================================================
  // CLOSE FILTER
  // ==========================================================

  setState(() {
    _selectedEmployeeId = employeeId;

    _selectedEmployeeName = employeeName;

    _showEmployeeList = false;

    _filterExpanded = false;
  });

  // ==========================================================
  // SAVE RECENT SEARCH
  // ==========================================================

  unawaited(
    _addRecentSearch(recentSearch),
  );

  // ==========================================================
  // CALL EXISTING REPORT API
  // ==========================================================

  _fetchActivities();
}



// ============================================================
// RECENT SEARCHES UI
// ============================================================

Widget _buildRecentSearches() {
  if (!_showRecentSearches) {
    return const SizedBox.shrink();
  }

  final primary = context.primaryColor;

  final bool isDark =
      Theme.of(context).brightness == Brightness.dark;

  return AnimatedContainer(
    duration: const Duration(milliseconds: 250),

    width: double.infinity,

    margin: const EdgeInsets.only(
      top: 6,
      bottom: 5,
    ),

    padding: const EdgeInsets.fromLTRB(
      10, 0, 10, 10,
    ),

    decoration: BoxDecoration(
      color: isDark
          ? context.appColors.surfaceContainerHighest
          : primary.withValues(alpha: 0.035),

      borderRadius: BorderRadius.circular(12),

      border: Border.all(
        color: primary.withValues(
          alpha: isDark ? 0.35 : 0.18,
        ),
      ),

      boxShadow: [
        BoxShadow(
          color: primary.withValues(alpha: 0.025),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),

    child: Column(
      mainAxisSize: MainAxisSize.min,

      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        // ====================================================
        // HEADER
        // ====================================================

        Row(
          children: [
            Icon(
              Icons.history_rounded,
              size: 18,
              color: primary,
            ),

            const SizedBox(width: 6),

            Expanded(
              child: Text(
                'Recent Searches',

                style: AppTextStyles.labelLarge.copyWith(
                  color: context.primaryTextColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            TextButton(
              onPressed: _clearRecentSearches,

              style: TextButton.styleFrom(
                foregroundColor: primary,

                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                ),

                minimumSize: const Size(0, 34),

                tapTargetSize:
                    MaterialTapTargetSize.shrinkWrap,
              ),

              child: Text(
                'Clear All',

                style: AppTextStyles.labelSmall.copyWith(
                  color: primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),

        // ====================================================
        // RECENT SEARCH LIST
        // ====================================================

        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.sizeOf(context).height * 0.25,
          ),

          child: ListView.separated(
            shrinkWrap: true,

            padding: EdgeInsets.zero,

            itemCount: _recentSearches.length,

            separatorBuilder: (_, __) =>
                const SizedBox(height: 5),

            itemBuilder: (context, index) {
              final search = _recentSearches[index];

              return _buildRecentSearchItem(search);
            },
          ),
        ),
      ],
    ),
  );
}

// ============================================================
// RECENT SEARCH ITEM
// ============================================================

Widget _buildRecentSearchItem(
  EmployeeActivityRecentSearch search,
) {
  final primary = context.primaryColor;

  final String employeeName =
      search.employeeName.trim().isEmpty
          ? 'All Employees'
          : search.employeeName;

  return Material(
    color: context.cardBackgroundColor,

    borderRadius: BorderRadius.circular(9),

    child: InkWell(
      borderRadius: BorderRadius.circular(9),

      onTap: () => _selectRecentSearch(search),

      child: Container(
        padding: const EdgeInsets.fromLTRB(
          8, 6, 4, 6,
        ),

        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),

          border: Border.all(
            color: primary.withValues(alpha: 0.13),
          ),
        ),

        child: Row(
          children: [
            // =================================================
            // HISTORY ICON
            // =================================================

            Container(
              width: 32,
              height: 32,

              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),

              child: Icon(
                Icons.history_rounded,
                size: 17,
                color: primary,
              ),
            ),

            const SizedBox(width: 8),

            // =================================================
            // EMPLOYEE AND DATE
            // =================================================

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                mainAxisSize: MainAxisSize.min,

                children: [
                  Text(
                    employeeName,

                    maxLines: 1,

                    overflow: TextOverflow.ellipsis,

                    style: AppTextStyles.buttonSmall.copyWith(
                      color: context.primaryTextColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 11,
                        color: context.secondaryTextColor,
                      ),

                      const SizedBox(width: 4),

                      Expanded(
                        child: Text(
                          search.activityDate,

                          maxLines: 1,

                          overflow: TextOverflow.ellipsis,

                          style: AppTextStyles.helperText
                              .copyWith(
                            color:
                                context.secondaryTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // =================================================
            // OPEN RECENT SEARCH
            // =================================================

            Icon(
              Icons.north_west_rounded,
              size: 15,
              color: context.secondaryTextColor,
            ),

            // =================================================
            // DELETE RECENT SEARCH
            // =================================================

            IconButton(
              tooltip: 'Remove recent search',

              onPressed: () {
                _deleteRecentSearch(search);
              },

              visualDensity: VisualDensity.compact,

              padding: EdgeInsets.zero,

              constraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),

              icon: Icon(
                Icons.close_rounded,
                size: 16,
                color: context.secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}


  // ============================================================
  // RESET
  // ============================================================

  // void _resetFilter() {
  //   _employeeSearchTimer?.cancel();

  //   setState(() {
  //     // ----------------------------------------
  //     // RESET TO LOGIN EMPLOYEE
  //     // ----------------------------------------

  //     _selectedEmployeeId = _loginEmployeeId;

  //     _selectedEmployeeName = _loginEmployeeName;

  //     _employeeController.text = _loginEmployeeName;

  //     _selectedDate = DateTime.now();

  //     _showEmployeeList = false;

  //     _filterExpanded = false;
  //   });

  //   context.read<EmployeeOutputBloc>().add(
  //     const ClearEmployeeSuggestionsEvent(),
  //   );

  //   FocusScope.of(context).unfocus();

  //   _fetchActivities();
  // }



// ============================================================
// RESET FILTER
// ============================================================

void _resetFilter() {
  if (!mounted) return;

  _employeeSearchTimer?.cancel();

  FocusScope.of(context).unfocus();

  setState(() {
    // Restore login employee.
    _selectedEmployeeId = _loginEmployeeId;

    _selectedEmployeeName = _loginEmployeeName;

    _employeeController.text = _loginEmployeeName;

    // Restore today's date.
    _selectedDate = DateTime.now();

    _showEmployeeList = false;

    _filterExpanded = false;
  });

  context.read<EmployeeOutputBloc>().add(
    const ClearEmployeeSuggestionsEvent(),
  );

  // Reload default report.
  _fetchActivities();
}



  // ============================================================
  // COUNT
  // ============================================================

  int _countActivity(List<EmployeeActivity> activities, String value) {
    final String search = value.toUpperCase();

    int count = 0;

    for (final item in activities) {
      try {
        final String activityName = item.activityName.toString().trim();

        if (activityName.isEmpty || activityName.toLowerCase() == 'null') {
          continue;
        }

        if (activityName.toUpperCase().contains(search)) {
          count++;
        }
      } catch (_) {
        // Ignore malformed activity.
      }
    }

    return count;
  }

  // ============================================================
  // REFRESH
  // ============================================================

  Future<void> _onRefresh() async {
    _fetchActivities();

    await context.read<EmployeeActivityBloc>().stream.firstWhere(
      (state) =>
          state.status == EmployeeActivityStatus.success ||
          state.status == EmployeeActivityStatus.failure,
    );
  }

  // ============================================================
  // EMPLOYEE LIST
  // ============================================================

  // Widget _buildEmployeeList(EmployeeOutputState state) {
  //   if (state.employeeLoading) {


      
  //     return Padding(
  //       padding: EdgeInsets.only(top: 6),
  //       child: LinearProgressIndicator(
  //         minHeight: 2,
  //         color: context.primaryColor,
  //       ),
  //     );
  //   }

  //   if (!_showEmployeeList) {
  //     return const SizedBox.shrink();
  //   }

  //   if (state.employees.isEmpty) {
  //     return Container(
  //       margin: const EdgeInsets.only(top: 5),
  //       padding: const EdgeInsets.all(10),
  //       decoration: BoxDecoration(
  //         color: context.appColors.surfaceContainerHighest,
  //         borderRadius: BorderRadius.circular(8),
  //       ),
  //       child: Row(
  //         children: [
  //           Icon(
  //             Icons.person_search_outlined,
  //             size: 18,
  //             color: context.secondaryTextColor,
  //           ),
  //           SizedBox(width: 7),
  //           Text(
  //             'No employee found',
  //             style: AppTextStyles.labelSmall.copyWith(
  //               color: context.secondaryTextColor,
  //             ),
  //           ),
  //         ],
  //       ),
  //     );
  //   }

  //   return Container(
  //     margin: const EdgeInsets.only(top: 5),
  //     constraints: const BoxConstraints(maxHeight: 180),
  //     decoration: BoxDecoration(
  //       color: context.cardBackgroundColor,
  //       borderRadius: BorderRadius.circular(9),
  //       border: Border.all(color: context.borderColor),
  //     ),
  //     child: ListView.separated(
  //       shrinkWrap: true,
  //       padding: EdgeInsets.zero,
  //       itemCount: state.employees.length,
  //       separatorBuilder: (_, __) => const Divider(height: 1),
  //       itemBuilder: (context, index) {
  //         final AssignEmployee employee = state.employees[index];

  //         final String id = employee.fldId.toString().trim();

  //         final String name = employee.fldAdmName.trim();

  //         if (name.isEmpty) {
  //           return const SizedBox.shrink();
  //         }

  //         final bool selected = id == _selectedEmployeeId;

  //         return InkWell(
  //           onTap: () => _selectEmployee(employee),
  //           child: Padding(
  //             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
  //             child: Row(
  //               children: [
  //                 CircleAvatar(
  //                   radius: 14,
  //                   backgroundColor: context.primaryColor.withValues(
  //                     alpha: 0.08,
  //                   ),
  //                   child: Text(
  //                     name[0].toUpperCase(),
  //                     style: AppTextStyles.labelSmall.copyWith(
  //                       color: context.primaryColor,
  //                     ),
  //                   ),
  //                 ),
  //                 const SizedBox(width: 8),
  //                 Expanded(
  //                   child: Text(
  //                     name,
  //                     maxLines: 1,
  //                     overflow: TextOverflow.ellipsis,
  //                     style: AppTextStyles.buttonSmall.copyWith(
  //                       fontWeight: selected
  //                           ? FontWeight.w700
  //                           : FontWeight.w500,
  //                       color: context.primaryTextColor,
  //                     ),
  //                   ),
  //                 ),
  //                 if (selected)
  //                   Icon(
  //                     Icons.check_circle_rounded,
  //                     size: 17,
  //                     color: context.primaryColor,
  //                   )
  //                 else
  //                   Icon(
  //                     Icons.chevron_right_rounded,
  //                     size: 17,
  //                     color: context.secondaryTextColor,
  //                   ),
  //               ],
  //             ),
  //           ),
  //         );
  //       },
  //     ),
  //   );
  // }



Widget _buildEmployeeList(EmployeeOutputState state) {
  // ==========================================================
  // CHECK EMPLOYEE SUGGESTIONS VISIBILITY
  // ==========================================================

  if (!_filterExpanded ||
      !_showEmployeeList ||
      _showRecentSearches ||
      !_employeeFocusNode.hasFocus) {
    return const SizedBox.shrink();
  }

  // ==========================================================
  // LOADING
  // ==========================================================

  if (state.employeeLoading) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: LinearProgressIndicator(
        minHeight: 2,
        color: context.primaryColor,
      ),
    );
  }

  // ==========================================================
  // EMPTY EMPLOYEE LIST
  // ==========================================================

  if (state.employees.isEmpty) {
    return Container(
      margin: const EdgeInsets.only(top: 5),

      padding: const EdgeInsets.all(10),

      decoration: BoxDecoration(
        color: context.appColors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),

      child: Row(
        children: [
          Icon(
            Icons.person_search_outlined,
            size: 18,
            color: context.secondaryTextColor,
          ),

          const SizedBox(width: 7),

          Expanded(
            child: Text(
              'No employee found',

              style: AppTextStyles.labelSmall.copyWith(
                color: context.secondaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // EMPLOYEE SUGGESTIONS
  // ==========================================================

  return Container(
    margin: const EdgeInsets.only(top: 5),

    constraints: const BoxConstraints(
      maxHeight: 180,
    ),

    decoration: BoxDecoration(
      color: context.cardBackgroundColor,

      borderRadius: BorderRadius.circular(9),

      border: Border.all(
        color: context.borderColor,
      ),
    ),

    child: ListView.separated(
      shrinkWrap: true,

      padding: EdgeInsets.zero,

      itemCount: state.employees.length,

      separatorBuilder: (_, __) =>
          const Divider(height: 1),

      itemBuilder: (context, index) {
        final AssignEmployee employee =
            state.employees[index];

        final String id =
            employee.fldId.toString().trim();

        final String name =
            employee.fldAdmName.trim();

        if (id.isEmpty ||
            name.isEmpty ||
            id == '0' ||
            id.toLowerCase() == 'null' ||
            name.toLowerCase() == 'null') {
          return const SizedBox.shrink();
        }

        final bool selected =
            id == _selectedEmployeeId;

        return InkWell(
          onTap: () => _selectEmployee(employee),

          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 8,
            ),

            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,

                  backgroundColor:
                      context.primaryColor.withValues(
                    alpha: 0.08,
                  ),

                  child: Text(
                    name[0].toUpperCase(),

                    style:
                        AppTextStyles.labelSmall.copyWith(
                      color: context.primaryColor,
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                Expanded(
                  child: Text(
                    name,

                    maxLines: 1,

                    overflow: TextOverflow.ellipsis,

                    style:
                        AppTextStyles.buttonSmall.copyWith(
                      fontWeight: selected
                          ? FontWeight.w700
                          : FontWeight.w500,

                      color: context.primaryTextColor,
                    ),
                  ),
                ),

                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.chevron_right_rounded,

                  size: 17,

                  color: selected
                      ? context.primaryColor
                      : context.secondaryTextColor,
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}



  // ============================================================
  // FILTER UI
  // ============================================================

  Widget _buildFilter() {
    return BlocBuilder<EmployeeOutputBloc, EmployeeOutputState>(
      builder: (context, employeeState) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          decoration: BoxDecoration(
            color: context.cardBackgroundColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: context.appColors.shadow.withValues(alpha: 0.035),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              // ================================================
              // FILTER HEADER
              // ================================================
              InkWell(
                onTap: _toggleFilter,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 32,
                        width: 32,
                        decoration: BoxDecoration(
                          color: context.primaryColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.filter_alt_outlined,
                          size: 17,
                          color: context.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Filter Activity',
                              style: AppTextStyles.labelLarge.copyWith(
                                color: context.primaryTextColor,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '${_selectedEmployeeName.isEmpty ? 'All Employees' : _selectedEmployeeName} • $_displayDate',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.helperText.copyWith(
                                color: context.secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedRotation(
                        turns: _filterExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 21,
                          color: context.secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ================================================
              // OPEN FILTER
              // ================================================
              if (_filterExpanded) ...[
                Divider(height: 1, color: context.borderColor),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ========================================
                      // EMPLOYEE
                      // ========================================
                      const _FilterLabel(
                        icon: Icons.person_outline_rounded,
                        title: 'Employee',
                      ),
                      const SizedBox(height: 4),



                      // TextField(
                      //   controller: _employeeController,
                      //   focusNode: _employeeFocusNode,
                      //   onTap: _onEmployeeFieldTap,
                      //   onChanged: _searchEmployee,
                      //   style: AppTextStyles.input,
                      //   decoration: InputDecoration(
                      //     hintText: 'Search employee',
                      //     filled: true,
                      //     fillColor: context.appColors.surfaceContainerHighest,
                      //     prefixIcon: Icon(
                      //       Icons.search_rounded,
                      //       size: 18,
                      //       color: context.primaryColor,
                      //     ),
                      //     suffixIcon: _employeeController.text.isNotEmpty
                      //         ? IconButton(
                      //             onPressed: _clearEmployee,
                      //             visualDensity: VisualDensity.compact,
                      //             icon: Icon(Icons.close_rounded, size: 17),
                      //           )
                      //         : null,
                      //     isDense: true,
                      //     contentPadding: const EdgeInsets.symmetric(
                      //       horizontal: 10,
                      //       vertical: 10,
                      //     ),
                      //     border: _inputBorder(),
                      //     enabledBorder: _inputBorder(),
                      //     focusedBorder: _inputBorder(
                      //       color: context.primaryColor,
                      //     ),
                      //   ),
                      // ),


                        TextField(
                          controller: _employeeController,

                          focusNode: _employeeFocusNode,

                          onTap: _onEmployeeFieldTap,

                          onChanged: _searchEmployee,

                          textInputAction: TextInputAction.search,

                          onSubmitted: (_) {
                            _searchReport();
                          },

                          style: AppTextStyles.input,

                          decoration: InputDecoration(
                            hintText: 'Search employee',

                            filled: true,

                            fillColor:
                                context.appColors.surfaceContainerHighest,

                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 18,
                              color: context.primaryColor,
                            ),

                            suffixIcon: _employeeController.text.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear employee',

                                    onPressed: _clearEmployee,

                                    visualDensity: VisualDensity.compact,

                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 17,
                                    ),
                                  )
                                : null,

                            isDense: true,

                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),

                            border: _inputBorder(),

                            enabledBorder: _inputBorder(),

                            focusedBorder: _inputBorder(
                              color: context.primaryColor,
                            ),
                          ),
                        ),

                      // ============================================================
                      // RECENT SEARCHES
                      // ============================================================

                      _buildRecentSearches(),

                      _buildEmployeeList(employeeState),

                      const SizedBox(height: 9),

                      // ========================================
                      // DATE
                      // ========================================
                      const _FilterLabel(
                        icon: Icons.calendar_month_outlined,
                        title: 'Activity Date',
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: _selectDate,
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          height: 42,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: context.appColors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 17,
                                color: context.primaryColor,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '$_displayDate  •  $_dayName',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: context.primaryTextColor,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 19,
                                color: context.secondaryTextColor,
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 9),

                      // ========================================
                      // BUTTONS
                      // ========================================
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _resetFilter,
                              icon: Icon(Icons.restart_alt_rounded, size: 16),
                              label: Text('Reset', style: AppTextStyles.button),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: context.secondaryTextColor,
                                minimumSize: const Size(0, 39),
                                padding: EdgeInsets.zero,
                                side: BorderSide(color: context.borderColor),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _searchReport,
                              icon: Icon(Icons.search_rounded, size: 16),
                              label: Text(
                                'Search',
                                style: AppTextStyles.button,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: context.primaryColor,
                                foregroundColor: context.onPrimaryColor,
                                elevation: 0,
                                minimumSize: const Size(0, 39),
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  OutlineInputBorder _inputBorder({Color? color}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: BorderSide(color: color ?? context.borderColor),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (!_loginEmployeeLoaded) {
      return Scaffold(
        backgroundColor: context.backgroundColor,
        appBar: CustomAppBar(
          backgroundColor: context.primaryColor,
          titleStyle: AppTextStyles.appBarTitle.copyWith(
            color: context.onPrimaryColor,
          ),
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20,
              color: context.onPrimaryColor,
            ),
            onPressed: () => context.go(AppRouter.home),
          ),
          title: 'Employee Activity',
          showBackButton: true,
          onBackTap: () => context.go(AppRouter.home),
        ),
        body: const _LoadingView(),
      );
    }

    return Scaffold(
      backgroundColor: context.backgroundColor,

      appBar: CustomAppBar(
        backgroundColor: context.primaryColor,
        titleStyle: AppTextStyles.appBarTitle.copyWith(
          color: context.onPrimaryColor,
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: context.onPrimaryColor,
          ),
          onPressed: () => context.go(AppRouter.home),
        ),
        title: 'Employee Activity',
        showBackButton: true,
        onBackTap: () => context.go(AppRouter.home),
        actionIcon: Icons.refresh_rounded,
        onActionIconTap: _fetchActivities,
      ),

      body: BlocBuilder<EmployeeActivityBloc, EmployeeActivityState>(
        builder: (context, state) {
          final List<EmployeeActivity> activities = state.activities;

          return Column(
            children: [
             // _buildFilter(),

              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: (
                    (MediaQuery.sizeOf(context).height -
                    MediaQuery.viewInsetsOf(context).bottom -
                    MediaQuery.paddingOf(context).top -
                    kToolbarHeight) * 0.80
                  ).clamp(0.0, 500.0).toDouble(),
                ),

                child: SingleChildScrollView(
                  child: _buildFilter(),
                ),
              ),

              const SizedBox(height: 4),

              Expanded(
                child: Builder(
                  builder: (context) {
                    if (state.status == EmployeeActivityStatus.loading) {
                      return const _LoadingView();
                    }

                    if (state.status == EmployeeActivityStatus.failure) {
                      return _ErrorView(
                        message: state.errorMessage ?? 'Something went wrong',
                        onRetry: _fetchActivities,
                      );
                    }

                    if (activities.isEmpty) {
                      return RefreshIndicator(
                        color: context.primaryColor,
                        onRefresh: _onRefresh,
                        child: const _EmptyView(),
                      );
                    }

                    return RefreshIndicator(
                      color: context.primaryColor,
                      onRefresh: _onRefresh,
                      child: _ActivityContent(
                        employeeName: _selectedEmployeeName.isEmpty
                            ? 'All Employees'
                            : _selectedEmployeeName,
                        displayDate: _displayDate,
                        dayName: _dayName,
                        activities: activities,
                        countIn: _countActivity(activities, 'IN PUNCH'),
                        countOut: _countActivity(activities, 'OUT PUNCH'),
                        countFarmer: _countActivity(activities, 'FARMER'),
                        countDealer: _countActivity(activities, 'DEALER'),
                        countLocation: _countActivity(
                          activities,
                          'SHARE LOCATION',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================================
// FILTER LABEL
// ============================================================================

class _FilterLabel extends StatelessWidget {
  final IconData icon;
  final String title;

  const _FilterLabel({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: context.primaryColor),
        const SizedBox(width: 4),
        Text(
          title,
          style: AppTextStyles.labelSmall.copyWith(
            color: context.secondaryTextColor,
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// ACTIVITY CONTENT
// ============================================================================

class _ActivityContent extends StatelessWidget {
  final String employeeName;
  final String displayDate;
  final String dayName;

  final List<EmployeeActivity> activities;

  final int countIn;
  final int countOut;
  final int countFarmer;
  final int countDealer;
  final int countLocation;

  const _ActivityContent({
    required this.employeeName,
    required this.displayDate,
    required this.dayName,
    required this.activities,
    required this.countIn,
    required this.countOut,
    required this.countFarmer,
    required this.countDealer,
    required this.countLocation,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),

      padding: const EdgeInsets.fromLTRB(12, 6, 12, 20),

      children: [
        // ======================================================
        // SELECTED EMPLOYEE - COMPACT
        // ======================================================
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: context.primaryColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: context.borderColor),
          ),
          child: Row(
            children: [
              Container(
                height: 32,
                width: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.primaryColor.withValues(alpha: 0.08),
                ),
                child: Icon(
                  Icons.person_rounded,
                  size: 17,
                  color: context.primaryColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employeeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.listTitle.copyWith(
                        color: context.primaryTextColor,
                      ),
                    ),
                    Text(
                      '$displayDate • $dayName',
                      style: AppTextStyles.caption.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // ======================================================
        // SUMMARY
        // ======================================================
        Text(
          'Activity Summary',
          style: AppTextStyles.cardTitle.copyWith(
            color: context.primaryTextColor,
          ),
        ),

        const SizedBox(height: 7),

        SizedBox(
          height: 55.h,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            children: [
              ActivitySummaryCard(
                title: 'IN Punch',
                count: countIn,
                icon: Icons.login_rounded,
                color: context.primaryColor,
              ),
              const SizedBox(width: 8),
              ActivitySummaryCard(
                title: 'OUT Punch',
                count: countOut,
                icon: Icons.logout_rounded,
                color: context.appColors.error,
              ),
              const SizedBox(width: 8),
              ActivitySummaryCard(
                title: 'Farmer Visit',
                count: countFarmer,
                icon: Icons.agriculture_rounded,
                color: context.appColors.secondary,
              ),
              const SizedBox(width: 8),
              ActivitySummaryCard(
                title: 'Dealer Visit',
                count: countDealer,
                icon: Icons.storefront_rounded,
                color: context.appColors.secondary,
              ),
              const SizedBox(width: 8),
              ActivitySummaryCard(
                title: 'Location',
                count: countLocation,
                icon: Icons.location_on_rounded,
                color: context.appColors.tertiary,
              ),
            ],
          ),
        ),

        const SizedBox(height: 15),

        // ======================================================
        // TIMELINE HEADER
        // ======================================================
        Row(
          children: [
            Expanded(
              child: Text(
                'Activity Timeline',
                style: AppTextStyles.cardTitle.copyWith(
                  color: context.primaryTextColor,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: context.primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(
                '${activities.length} Activities',
                style: AppTextStyles.labelSmall.copyWith(
                  color: context.primaryColor,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        // ======================================================
        // TIMELINE
        // ======================================================
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: activities.length,
          itemBuilder: (context, index) {
            final EmployeeActivity activity = activities[index];

            return ActivityTimelineItem(
              activity: activity,
              isFirst: index == 0,
              isLast: index == activities.length - 1,
            );
          },
        ),
      ],
    );
  }
}

// ============================================================================
// LOADING
// ============================================================================

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CircularProgressIndicator(
        color: context.primaryColor,
        strokeWidth: 2.5,
      ),
    );
  }
}

// ============================================================================
// EMPTY
// ============================================================================

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        SizedBox(height: 65),
        Icon(Icons.event_busy_rounded, size: 48, color: context.primaryColor),
        SizedBox(height: 12),
        Center(
          child: Text(
            'No Activity Found',
            style: AppTextStyles.headingMedium.copyWith(
              color: context.primaryTextColor,
            ),
          ),
        ),
        SizedBox(height: 5),
        Center(
          child: Text(
            'No activity found for selected employee and date.',
            textAlign: TextAlign.center,
            style: AppTextStyles.labelSmall.copyWith(
              color: context.secondaryTextColor,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// ERROR
// ============================================================================

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 45,
              color: context.appColors.error,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: Icon(Icons.refresh_rounded, size: 17),
              label: Text('Retry', style: AppTextStyles.button),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.primaryColor,
                foregroundColor: context.onPrimaryColor,
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
