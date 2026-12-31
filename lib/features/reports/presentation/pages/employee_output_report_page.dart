import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:solufine/core/theme/typography/app_text_styles.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:solufine/core/di/database_di.dart';
import 'package:solufine/core/router/app_router.dart';
import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';
import 'package:solufine/features/reports/data/modles/recent_search_for_empoutput_report_model.dart';
import 'package:solufine/features/reports/domain/entities/assign_employee.dart';
import 'package:solufine/features/reports/domain/entities/employee_output_report.dart';
import 'package:solufine/features/reports/presentation/bloc/employee_output_bloc.dart';
import 'package:solufine/features/reports/presentation/bloc/employee_output_event.dart';
import 'package:solufine/features/reports/presentation/bloc/employee_output_state.dart';
import 'package:solufine/features/reports/presentation/widgets/employee_output_details_dialog.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../widgets/employee_output_card.dart';
import '../widgets/employee_output_empty.dart';
import '../widgets/employee_output_filter.dart';
import '../widgets/employee_output_statistics.dart';

class EmployeeOutputReportPage extends StatefulWidget {
  final String userId;

  const EmployeeOutputReportPage({super.key, required this.userId});

  @override
  State<EmployeeOutputReportPage> createState() =>
      _EmployeeOutputReportPageState();
}

class _EmployeeOutputReportPageState extends State<EmployeeOutputReportPage> {


// ============================================================
// RECENT SEARCHES
// ============================================================


// ================= VOICE SEARCH =================

final stt.SpeechToText _speech = stt.SpeechToText();

bool _isListening = false;

bool _voiceBusy = false;

Timer? _speechTimer;

int _voiceSession = 0;

// NEW
final FocusNode _employeeSearchFocusNode = FocusNode();


List<EmployeeReportRecentSearch> _recentSearches = [];

static const int _maxRecentSearches = 10;

String get _recentSearchKey =>
    'employee_output_recent_searches_${widget.userId}';

late final Future<void> _historyReady;

Future<void> _historyWrite = Future<void>.value();

//bool get _showRecentSearches =>showFilters && _recentSearches.isNotEmpty;

    bool get _showRecentSearches =>
    showFilters &&
    _employeeSearchFocusNode.hasFocus &&
    employeeController.text.trim().isEmpty &&
    _recentSearches.isNotEmpty &&
    !_isListening &&
    !_voiceBusy;


// =======================End=====================================


  // ============================================================
  // CONTROLLERS
  // ============================================================

  final TextEditingController employeeController = TextEditingController();

  // ============================================================
  // FILTER VALUES
  // ============================================================

  late String fromDate;
  late String toDate;

  String employeeId = '';

  // ============================================================
  // UI STATE
  // ============================================================

  bool showFilters = false;

  Timer? _employeeSearchTimer;

  // ============================================================
  // COMPACT SPACING
  // ============================================================

  static const double _pageHorizontalPadding = 10;
  static const double _pageTopPadding = 8;
  static const double _pageBottomPadding = 12;

  static const double _headerFilterSpacing = 6;
  static const double _filterContentSpacing = 8;
  static const double _statisticsTitleSpacing = 8;
  static const double _titleTableSpacing = 5;

  // ============================================================
  // INIT
  // ============================================================

  // @override
  // void initState() {
  //   super.initState();

  //   final String today = DateFormat('dd-MM-yyyy').format(DateTime.now());

  //   fromDate = today;
  //   toDate = today;

  //   WidgetsBinding.instance.addPostFrameCallback((_) {
  //     if (!mounted) return;

  //     _loadReport();
  //   });
  // }


 @override
void initState() {
  super.initState();

  final String today =
      DateFormat('dd-MM-yyyy').format(DateTime.now());

  fromDate = today;
  toDate = today;

  // NEW: Listen for search box focus changes.
  _employeeSearchFocusNode.addListener(
    _onEmployeeSearchFocusChanged,
  );

  // NEW: Listen for search text changes.
  employeeController.addListener(
    _onEmployeeSearchTextChanged,
  );

  // Load recent searches.
  _historyReady = _loadRecentSearches();

  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;

    _loadReport();
  });
}

  // ============================================================
  // LOAD REPORT
  // ============================================================

  void _loadReport() {
    if (!mounted) return;

    context.read<EmployeeOutputBloc>().add(
      GetEmployeeOutputReportEvent(
        logUserId: widget.userId,
        employeeId: employeeId,
        fromDate: fromDate,
        toDate: toDate,
        employeeName: employeeController.text.trim(),
        startLimit: '0',
      ),
    );
  }

  // ============================================================
  // SEARCH EMPLOYEE
  // ============================================================

  // void _searchEmployee(String value) {
  //   _employeeSearchTimer?.cancel();

  //   final String search = value.trim();

  //   if (mounted) {
  //     setState(() {});
  //   }

  //   if (search.isEmpty) {
  //     context.read<EmployeeOutputBloc>().add(
  //       const ClearEmployeeSuggestionsEvent(),
  //     );

  //     return;
  //   }

  //   _employeeSearchTimer = Timer(const Duration(milliseconds: 400), () {
  //     if (!mounted) return;

  //     context.read<EmployeeOutputBloc>().add(
  //       SearchEmployeesEvent(logUserId: widget.userId, search: search),
  //     );
  //   });
  // }

void _onEmployeeSearchFocusChanged() {
  if (!mounted) return;

  setState(() {});
}

void _onEmployeeSearchTextChanged() {
  if (!mounted) return;

  setState(() {});
}

void _searchEmployee(String value) {
  if (!mounted) return;

  _employeeSearchTimer?.cancel();

  final String search = value.trim();

  // If user removes all characters manually.
  if (search.isEmpty) {
    _clearEmployee();
    return;
  }

  setState(() {
    // Remove previously selected employee ID.
    employeeId = '';
  });

  _employeeSearchTimer = Timer(
    const Duration(milliseconds: 400),
    () {
      if (!mounted) return;

      context.read<EmployeeOutputBloc>().add(
        SearchEmployeesEvent(
          logUserId: widget.userId,
          search: search,
        ),
      );
    },
  );
}



  // ============================================================
  // SELECT EMPLOYEE
  // ============================================================

  // void _selectEmployee(AssignEmployee employee) {
  //   setState(() {
  //     employeeId = employee.fldId.toString();

  //     employeeController.text = employee.fldAdmName.toString();
  //   });

  //   context.read<EmployeeOutputBloc>().add(
  //     const ClearEmployeeSuggestionsEvent(),
  //   );

  //   FocusScope.of(context).unfocus();
  // }


void _selectEmployee(AssignEmployee employee) {
  _cancelVoiceSearch();

  _employeeSearchTimer?.cancel();

  setState(() {
    employeeId = employee.fldId.toString();

    employeeController.text =
        employee.fldAdmName.toString();
  });

  context.read<EmployeeOutputBloc>().add(
    const ClearEmployeeSuggestionsEvent(),
  );

  FocusScope.of(context).unfocus();
}



  // ============================================================
  // CLEAR EMPLOYEE
  // ============================================================

  // void _clearEmployee() {
  //   setState(() {
  //     employeeController.clear();
  //     employeeId = '';
  //   });

  //   context.read<EmployeeOutputBloc>().add(
  //     const ClearEmployeeSuggestionsEvent(),
  //   );
  // }



  void _clearEmployee() {
  if (!mounted) return;

  _cancelVoiceSearch();

  _employeeSearchTimer?.cancel();

  setState(() {
    employeeController.clear();

    // Important: clear previously selected employee ID.
    employeeId = '';
  });

  context.read<EmployeeOutputBloc>().add(
    const ClearEmployeeSuggestionsEvent(),
  );

  FocusScope.of(context).unfocus();

  // Important: reload all employee report data.
  _loadReport();
}

//========================Recent search=========================================



//---------------------------for speech to text ------------------------------------------------
Future<void> _toggleVoiceSearch() async {
  if (_voiceBusy) return;

  setState(() {
    _voiceBusy = true;
  });

  //final session = ++_voiceSession;

  final session = _isListening? _voiceSession: ++_voiceSession;

  try {
    // Stop if microphone is already active.
    if (_isListening) {
      await _speech.stop();
      return;
    }

    // Close keyboard.
    FocusScope.of(context).unfocus();

    final available = await _speech.initialize(
      options: [
        stt.SpeechToText.androidNoBluetooth,
      ],
    );

    if (!mounted || session != _voiceSession) return;

    if (!available) {
      _showVoiceMessage(
        'Speech recognition unavailable. '
        'Please check microphone permission.',
      );
      return;
    }

    setState(() {
      _isListening = true;
    });

    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        listenMode: stt.ListenMode.search,
        autoPunctuation: false,
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
      ),

      onResult: (result) {
        if (!mounted || session != _voiceSession) {
          return;
        }

        final recognizedText =
            result.recognizedWords.trim();

        if (recognizedText.isEmpty) return;

        // Update SAME employee search field.
        employeeController.value = TextEditingValue(
          text: recognizedText,
          selection: TextSelection.collapsed(
            offset: recognizedText.length,
          ),
        );

        // Call existing employee suggestions API.
        _searchEmployee(recognizedText);
      },
    );

    if (!mounted || session != _voiceSession) {
      await _speech.cancel();
      return;
    }

    _monitorSpeechStatus();

  } catch (error) {
    _showVoiceMessage('Unable to start voice search.');

    debugPrint('Speech recognition error: $error');

  } finally {
    if (mounted) {
      setState(() {
        _voiceBusy = false;
        _isListening = _speech.isListening;
      });
    }
  }
}

void _monitorSpeechStatus() {
  _speechTimer?.cancel();

  _speechTimer = Timer.periodic(
    const Duration(milliseconds: 200),
    (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final listening = _speech.isListening;

      if (_isListening != listening) {
        setState(() {
          _isListening = listening;
        });
      }

      if (!listening) {
        timer.cancel();
      }
    },
  );
}

void _cancelVoiceSearch() {
  _voiceSession++;

  _speechTimer?.cancel();

  if (_isListening || _voiceBusy) {
    unawaited(_cancelSpeechSafely());
  }

  if (mounted && _isListening) {
    setState(() {
      _isListening = false;
    });
  }
}

Future<void> _cancelSpeechSafely() async {
  try {
    await _speech.cancel();
  } catch (error) {
    debugPrint('Cancel speech error: $error');
  }
}


void _showVoiceMessage(String message) {
  if (!mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
    ),
  );
}

Widget _buildEmployeeFilter(EmployeeOutputState state) {
  final primary = context.primaryColor;

  return Container(
    width: double.infinity,

    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,

      borderRadius: BorderRadius.circular(12),

      border: Border.all(
        color: primary.withValues(alpha: 0.15),
      ),
    ),

    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [

        // ======================================
        // FILTER HEADER
        // ======================================

        InkWell(
          borderRadius: BorderRadius.circular(12),

          onTap: () {
            if (showFilters) {
              _cancelVoiceSearch();
            }

            setState(() {
              showFilters = !showFilters;
            });
          },

          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),

            child: Row(
              children: [

                Icon(
                  Icons.tune_rounded,
                  color: primary,
                  size: 20,
                ),

                const SizedBox(width: 8),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [

                      Text(
                        'Filters',
                        style: TextStyle(
                          color: context.cardTextColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      if (!showFilters)
                        Text(
                          '$fromDate - $toDate',

                          style: TextStyle(
                            color:
                                context.secondaryTextColor,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ),

                Icon(
                  showFilters
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,

                  color: primary,
                ),
              ],
            ),
          ),
        ),

        if (showFilters)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              10, 0, 10, 10,
            ),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                // ==================================
                // SINGLE SEARCH FIELD WITH MIC
                // ==================================

          
                // EMPLOYEE SEARCH BOX
                _buildEmployeeSearchBar(),

                // RECENT SEARCHES
                _buildRecentSearches(),

                // ==================================
                // EMPLOYEE SUGGESTIONS
                // ==================================

                if (state.employeeLoading)
                  Padding(
                    padding: const EdgeInsets.all(10),

                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,

                        child: CircularProgressIndicator(
                          color: primary,
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  )

                else if (
                    state.employees.isNotEmpty &&
                    employeeController.text.trim()
                        .isNotEmpty &&
                    employeeId.isEmpty
                )
                  Container(
                    margin:
                        const EdgeInsets.only(top: 5),

                    constraints: const BoxConstraints(
                      maxHeight: 200,
                    ),

                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(10),

                      border: Border.all(
                        color: primary.withValues(
                          alpha: 0.15,
                        ),
                      ),
                    ),

                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,

                      itemCount: state.employees.length,

                      separatorBuilder: (_, __) =>
                          const Divider(height: 1),

                      itemBuilder: (context, index) {
                        final employee =
                            state.employees[index];

                        return ListTile(
                          dense: true,

                          leading: Icon(
                            Icons.person_outline_rounded,
                            color: primary,
                            size: 20,
                          ),

                          title: Text(
                            employee.fldAdmName.toString(),

                            style: TextStyle(
                              color: context.cardTextColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),

                          onTap: () {
                            _selectEmployee(employee);
                          },
                        );
                      },
                    ),
                  ),

                const SizedBox(height: 10),

                // ==================================
                // DATE FILTERS
                // ==================================

                Row(
                  children: [

                    Expanded(
                      child: _buildReportDateField(
                        label: 'From Date',
                        value: fromDate,
                        onTap: _selectFromDate,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: _buildReportDateField(
                        label: 'To Date',
                        value: toDate,
                        onTap: _selectToDate,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // ==================================
                // RESET AND SEARCH
                // ==================================

                Row(
                  children: [

                    Expanded(
                      child: OutlinedButton(
                        onPressed: _resetFilters,

                        style: OutlinedButton.styleFrom(
                          foregroundColor: primary,

                          minimumSize: const Size(0, 40),

                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                        ),

                        child: const Text('Reset'),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isListening || _voiceBusy
                            ? null
                            : _searchReport,

                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,

                          foregroundColor:
                              context.onPrimaryColor,

                          elevation: 0,

                          minimumSize:
                              const Size(0, 40),

                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                        ),

                        icon: const Icon(
                          Icons.search_rounded,
                          size: 18,
                        ),

                        label: const Text('Search'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

Widget _buildEmployeeSearchBar() {
  final primary = context.primaryColor;

  final micColor = _isListening
      ? Colors.red
      : primary;

  return AnimatedContainer(
    duration: const Duration(milliseconds: 200),

    height: 48,

    decoration: BoxDecoration(
      color: primary.withValues(alpha: 0.04),

      borderRadius: BorderRadius.circular(10),

      border: Border.all(
        color: _isListening
            ? Colors.red
            : primary.withValues(alpha: 0.25),
      ),
    ),

    // child: TextField(
    //   controller: employeeController,
    //   textInputAction: TextInputAction.search,

    //   readOnly: _isListening || _voiceBusy,

    //   onChanged: (value) {
    //     _cancelVoiceSearch();
    //     _searchEmployee(value);
    //   },

    //   onSubmitted: (_) {
    //     if (!_isListening && !_voiceBusy) {
    //       _searchReport();
    //     }
    //   },



        child: TextField(
        controller: employeeController,

        // NEW
        focusNode: _employeeSearchFocusNode,

        textInputAction: TextInputAction.search,

        readOnly: _isListening || _voiceBusy,

        onChanged: (value) {
          _cancelVoiceSearch();
          _searchEmployee(value);
        },

        onSubmitted: (_) {
          if (!_isListening && !_voiceBusy) {
            _searchReport();
          }
        },

      style: TextStyle(
        color: context.cardTextColor,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),

      decoration: InputDecoration(

        hintText: _isListening
            ? 'Listening...'
            : 'Search employee name...',

        hintStyle: TextStyle(
          color: _isListening
              ? Colors.red
              : context.secondaryTextColor,
          fontSize: 12,
        ),

        prefixIcon: Icon(
          Icons.search_rounded,
          color: primary,
          size: 21,
        ),

        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,

          children: [

            // ====================================
            // CLEAR ICON - CONDITIONAL
            // ====================================

            if (
                employeeController.text.isNotEmpty &&
                !_isListening &&
                !_voiceBusy
            )
              IconButton(
                tooltip: 'Clear Search',

                onPressed: _clearEmployee,

                visualDensity: VisualDensity.compact,

                icon: Icon(
                  Icons.close_rounded,
                  color: context.secondaryTextColor,
                  size: 19,
                ),
              ),

            // ====================================
            // MICROPHONE ICON - ALWAYS VISIBLE
            // ====================================

            IconButton(
              tooltip: _isListening
                  ? 'Stop Listening'
                  : 'Voice Search',

              onPressed: _voiceBusy
                  ? null
                  : _toggleVoiceSearch,

              icon: AnimatedContainer(
                duration:
                    const Duration(milliseconds: 200),

                padding: const EdgeInsets.all(6),

                decoration: BoxDecoration(
                  color: micColor.withValues(
                    alpha: 0.10,
                  ),

                  shape: BoxShape.circle,
                ),

                child: _voiceBusy
                    ? SizedBox(
                        width: 18,
                        height: 18,

                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: primary,
                        ),
                      )
                    : Icon(
                        _isListening
                            ? Icons.mic_rounded
                            : Icons.mic_none_rounded,

                        color: micColor,
                        size: 21,
                      ),
              ),
            ),
          ],
        ),

        suffixIconConstraints: const BoxConstraints(
          minHeight: 44,
        ),

        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,

        isDense: true,

        contentPadding: const EdgeInsets.symmetric(
          vertical: 14,
        ),
      ),
    ),
  );
}

Widget _buildReportDateField({
  required String label,
  required String value,
  required VoidCallback onTap,
}) {
  final primary = context.primaryColor;

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,

    children: [

      Text(
        label,

        style: TextStyle(
          color: context.secondaryTextColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),

      const SizedBox(height: 5),

      InkWell(
        onTap: onTap,

        borderRadius: BorderRadius.circular(8),

        child: Container(
          height: 43,

          padding: const EdgeInsets.symmetric(
            horizontal: 8,
          ),

          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),

            border: Border.all(
              color: primary.withValues(alpha: 0.25),
            ),
          ),

          child: Row(
            children: [

              Icon(
                Icons.calendar_today_rounded,
                color: primary,
                size: 16,
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  value,

                  style: TextStyle(
                    color: context.cardTextColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

//----------------------------------End--------------------------------------------------------------

 Future<void> _loadRecentSearches() async {
  if (widget.userId.isEmpty || widget.userId == '0') {
    return;
  }

  try {
    final prefs = await SharedPreferences.getInstance();

    final savedList =
        prefs.getStringList(_recentSearchKey) ?? [];

    final List<EmployeeReportRecentSearch> searches = [];

    for (final item in savedList) {
      try {
        final search = EmployeeReportRecentSearch.fromJson(
          Map<String, dynamic>.from(jsonDecode(item)),
        );

        final formatter = DateFormat('dd-MM-yyyy');
        final from = formatter.parseStrict(search.fromDate);
        final to = formatter.parseStrict(search.toDate);

        if (!from.isAfter(to) &&
            !from.isBefore(DateTime(2020)) &&
            !to.isAfter(DateTime(2100))) {
          searches.add(search);
        }
      } catch (error) {
        debugPrint('Invalid recent search: $error');
      }
    }

    if (!mounted) return;

    setState(() {
      _recentSearches =
          searches.take(_maxRecentSearches).toList();
    });

  } catch (error) {
    debugPrint('Load recent searches error: $error');
  }
}

Future<void> _saveRecentSearches() {
  if (widget.userId.isEmpty || widget.userId == '0') {
    return Future<void>.value();
  }

  final key = _recentSearchKey;

  final List<String> data = _recentSearches
      .map((item) => jsonEncode(item.toJson()))
      .toList();

  _historyWrite = _historyWrite.then((_) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setStringList(key, data);

    } catch (error) {
      debugPrint('Save recent searches error: $error');
    }
  });

  return _historyWrite;
}

Future<void> _addRecentSearch(
  EmployeeReportRecentSearch search,
) async {
  await _historyReady;

  if (!mounted ||
      widget.userId.isEmpty ||
      widget.userId == '0') {
    return;
  }

  setState(() {
    // Remove duplicate employee and date range.
    _recentSearches.removeWhere(
      (item) => item.isSameSearch(search),
    );

    // Latest search at first position.
    _recentSearches.insert(0, search);

    // Keep only latest 10.
    _recentSearches = _recentSearches
        .take(_maxRecentSearches)
        .toList();
  });

  await _saveRecentSearches();
}

Future<void> _deleteRecentSearch(
  EmployeeReportRecentSearch search,
) async {
  if (!mounted) return;

  setState(() {
    _recentSearches.removeWhere(
      (item) => item.isSameSearch(search),
    );
  });

  await _saveRecentSearches();
}

Future<void> _clearRecentSearches() async {
  if (!mounted) return;

  setState(() {
    _recentSearches.clear();
  });

  await _saveRecentSearches();
}

void _selectRecentSearch(
  EmployeeReportRecentSearch search,
) {
  if (!mounted) return;

  _employeeSearchTimer?.cancel();

  FocusScope.of(context).unfocus();

  setState(() {
    employeeId = search.employeeId;

    employeeController.value = TextEditingValue(
      text: search.employeeName,
      selection: TextSelection.collapsed(
        offset: search.employeeName.length,
      ),
    );

    fromDate = search.fromDate;
    toDate = search.toDate;
  });

  // Automatically call report API and update history.
  _searchReport();
}

Widget _buildRecentSearches() {
  if (!_showRecentSearches) {
    return const SizedBox.shrink();
  }

  final primary = context.primaryColor;

  final isDark =
      Theme.of(context).brightness == Brightness.dark;

  return AnimatedContainer(
    duration: const Duration(milliseconds: 250),
    width: double.infinity,

    margin: const EdgeInsets.only(
      top: 6,
      bottom: 5,
    ),

    padding: const EdgeInsets.fromLTRB(
      12, 0, 12, 12,
    ),

    decoration: BoxDecoration(
      color: isDark
          ? const Color(0xFF252936)
          : const Color(0xFFF5F8FF),

      borderRadius: BorderRadius.circular(14),

      border: Border.all(
        color: primary.withValues(
          alpha: isDark ? 0.35 : 0.20,
        ),
      ),

      boxShadow: [
        BoxShadow(
          color: primary.withValues(alpha: 0.05),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    ),

    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,

      children: [

        // ========================================
        // HEADER
        // ========================================

        Row(
          children: [
            Icon(
              Icons.history_rounded,
              color: primary,
              size: 18,
            ),

            const SizedBox(width: 6),

            Expanded(
              child: Text(
                'Recent Searches',
                style: TextStyle(
                  color: context.cardTextColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),

            TextButton(
              onPressed: _clearRecentSearches,

              style: TextButton.styleFrom(
                foregroundColor: primary,

                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                ),

                minimumSize: const Size(0, 32),

                tapTargetSize:
                    MaterialTapTargetSize.shrinkWrap,
              ),

              child: const Text(
                'Clear all',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),

        // ========================================
        // RECENT SEARCH ITEMS
        // ========================================

        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.sizeOf(context).height * 0.25,
          ),

          child: SingleChildScrollView(
            child: Wrap(
              spacing: 7,
              runSpacing: 8,

              children: _recentSearches.map((search) {
                return _buildRecentSearchItem(search);
              }).toList(),
            ),
          ),
        ),
      ],
    ),
  );
}


Widget _buildRecentSearchItem(
  EmployeeReportRecentSearch search,
) {
  final primary = context.primaryColor;

  return Material(
    color: primary.withValues(alpha: 0.06),
    borderRadius: BorderRadius.circular(12),

    child: InkWell(
      borderRadius: BorderRadius.circular(12),

      onTap: () => _selectRecentSearch(search),

      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 280,
        ),

        padding: const EdgeInsets.fromLTRB(
          9, 6, 5, 6,
        ),

        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),

          border: Border.all(
            color: primary.withValues(alpha: 0.25),
          ),
        ),

        child: Row(
          mainAxisSize: MainAxisSize.min,

          children: [

            // EMPLOYEE AND DATE

            Flexible(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                mainAxisSize: MainAxisSize.min,

                children: [

                  // Employee Name
                  Text(
                    search.displayName,

                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,

                    style: TextStyle(
                      color: context.cardTextColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 3),

                  // From Date - To Date
                  Row(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        color: primary,
                        size: 11,
                      ),

                      const SizedBox(width: 4),

                      Flexible(
                        child: Text(
                          search.fromDate == search.toDate
                              ? search.fromDate
                              : '${search.fromDate} - '
                                '${search.toDate}',

                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,

                          style: TextStyle(
                            color: context.secondaryTextColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 6),

            // REMOVE BUTTON

            IconButton(
              tooltip: 'Remove recent search',

              onPressed: () =>
                  _deleteRecentSearch(search),

              visualDensity: VisualDensity.compact,

              icon: Icon(
                Icons.cancel_rounded,
                color: primary,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

//========================Recent search=========================================


  // ============================================================
  // SELECT FROM DATE
  // ============================================================

  Future<void> _selectFromDate() async {
    DateTime initialDate;

    try {
      initialDate = DateFormat('dd-MM-yyyy').parse(fromDate);
    } catch (_) {
      initialDate = DateTime.now();
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked == null || !mounted) return;

    setState(() {
      fromDate = DateFormat('dd-MM-yyyy').format(picked);

      final DateTime currentTo = DateFormat('dd-MM-yyyy').parse(toDate);

      if (picked.isAfter(currentTo)) {
        toDate = fromDate;
      }
    });
  }

  // ============================================================
  // SELECT TO DATE
  // ============================================================

  Future<void> _selectToDate() async {
    DateTime initialDate;
    DateTime minimumDate;

    try {
      initialDate = DateFormat('dd-MM-yyyy').parse(toDate);
    } catch (_) {
      initialDate = DateTime.now();
    }

    try {
      minimumDate = DateFormat('dd-MM-yyyy').parse(fromDate);
    } catch (_) {
      minimumDate = DateTime.now();
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(minimumDate)
          ? minimumDate
          : initialDate,
      firstDate: minimumDate,
      lastDate: DateTime(2100),
    );

    if (picked == null || !mounted) return;

    setState(() {
      toDate = DateFormat('dd-MM-yyyy').format(picked);
    });
  }

  // ============================================================
  // RESET FILTERS
  // ============================================================

 void _resetFilters() {
  _cancelVoiceSearch();

  _employeeSearchTimer?.cancel();

  final String today =
      DateFormat('dd-MM-yyyy').format(DateTime.now());

  setState(() {
    employeeController.clear();

    employeeId = '';

    fromDate = today;
    toDate = today;
  });

  context.read<EmployeeOutputBloc>().add(
    const ClearEmployeeSuggestionsEvent(),
  );

  FocusScope.of(context).unfocus();

  _loadReport();
}

  // ============================================================
  // SEARCH REPORT
  // ============================================================

  // void _searchReport() {
  //   FocusScope.of(context).unfocus();

  //   context.read<EmployeeOutputBloc>().add(
  //     const ClearEmployeeSuggestionsEvent(),
  //   );

  //   _loadReport();
  // }


void _searchReport() {
  if (!mounted) return;

  _cancelVoiceSearch();

  _employeeSearchTimer?.cancel();

  FocusScope.of(context).unfocus();

  context.read<EmployeeOutputBloc>().add(
    const ClearEmployeeSuggestionsEvent(),
  );

  final search = EmployeeReportRecentSearch(
    employeeId: employeeId,
    employeeName: employeeController.text.trim(),
    fromDate: fromDate,
    toDate: toDate,
  );

  // Save latest search with date range.
  unawaited(_addRecentSearch(search));

  // Load report.
  _loadReport();
}



  // ============================================================
  // REFRESH REPORT
  // ============================================================

  Future<void> _refreshReport() async {
    _loadReport();

    await Future.delayed(const Duration(milliseconds: 300));
  }

  // ============================================================
  // OPEN EMPLOYEE DETAILS
  // ============================================================

  Future<void> _openEmployeeDetails(EmployeeOutputReport report) async {
    final selectedEmpId = report.empId;

    debugPrint('========== EMPLOYEE ROW CLICK ==========');
    debugPrint('Employee ID: $selectedEmpId');
    debugPrint('Employee Name: ${report.empName}');
    debugPrint('From Date: $fromDate');
    debugPrint('To Date: $toDate');

    if (selectedEmpId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Employee ID not available', style: AppTextStyles.body),
        ),
      );
      return;
    }

    final detailsBloc = getIt<EmployeeOutputBloc>();

    detailsBloc.add(
      EmployeeOutRepoDetailsEvent(
        empId: selectedEmpId,
        fromdate: fromDate,
        toDate: toDate,
      ),
    );

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return BlocProvider.value(
            value: detailsBloc,
            child: EmployeeOutputDetailsDialog(
              employeeName: report.empName,
              fromDate: fromDate,
              toDate: toDate,
            ),
          );
        },
      );
    } finally {
      await detailsBloc.close();
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  // @override
  // void dispose() {
  //   _employeeSearchTimer?.cancel();
  //   employeeController.dispose();

  //   super.dispose();
  // }

// @override
// void dispose() {
//   _voiceSession++;

//   _speechTimer?.cancel();
//   _employeeSearchTimer?.cancel();

//   if (_isListening || _voiceBusy) {
//     unawaited(_cancelSpeechSafely());
//   }

//   employeeController.dispose();

//   super.dispose();
// }


@override
void dispose() {
  _voiceSession++;

  _speechTimer?.cancel();

  _employeeSearchTimer?.cancel();

  if (_isListening || _voiceBusy) {
    unawaited(_cancelSpeechSafely());
  }

  // Remove listeners
  _employeeSearchFocusNode.removeListener(
    _onEmployeeSearchFocusChanged,
  );

  employeeController.removeListener(
    _onEmployeeSearchTextChanged,
  );

  // Dispose controller and focus node
  _employeeSearchFocusNode.dispose();

  employeeController.dispose();

  super.dispose();
}

  // ============================================================
  // BUILD
  // ============================================================

  // @override
  // Widget build(BuildContext context) {
  //   return Scaffold(
  //     backgroundColor: context.backgroundColor,

  //     // ========================================================
  //     // APP BAR
  //     // ========================================================
  //     appBar: CustomAppBar(
  //       title: 'Employee Output Report',
  //       backgroundColor: context.primaryColor,
  //       titleStyle: AppTextStyles.appBarTitle.copyWith(
  //         color: context.onPrimaryColor,
  //       ),
  //       leading: IconButton(
  //         icon: Icon(
  //           Icons.arrow_back_ios_new_rounded,
  //           size: 20,
  //           color: context.onPrimaryColor,
  //         ),
  //         onPressed: () => context.go(AppRouter.home),
  //       ),
  //       showBackButton: true,
  //       onBackTap: () => context.go(AppRouter.home),
  //     ),

  //     // ========================================================
  //     // BODY
  //     // ========================================================
  //     body: BlocListener<EmployeeOutputBloc, EmployeeOutputState>(
  //       listener: (context, state) {
  //         if (state.status == EmployeeOutputStatus.failure) {
  //           ScaffoldMessenger.of(context).hideCurrentSnackBar();

  //           ScaffoldMessenger.of(context).showSnackBar(
  //             SnackBar(
  //               content: Text(
  //                 state.errorMessage ?? 'Something went wrong',
  //                 style: AppTextStyles.body,
  //               ),
  //               behavior: SnackBarBehavior.floating,
  //             ),
  //           );
  //         }
  //       },

  //       child: RefreshIndicator(
  //         onRefresh: _refreshReport,

  //         child: BlocBuilder<EmployeeOutputBloc, EmployeeOutputState>(
  //           builder: (context, state) {
  //             return SingleChildScrollView(
  //               physics: const AlwaysScrollableScrollPhysics(),

  //               // OPTIMIZED PAGE PADDING
  //               padding: const EdgeInsets.fromLTRB(
  //                 _pageHorizontalPadding,
  //                 _pageTopPadding,
  //                 _pageHorizontalPadding,
  //                 _pageBottomPadding,
  //               ),

  //               child: Column(
  //                 crossAxisAlignment: CrossAxisAlignment.start,

  //                 children: [
  //                   // ========================================
  //                   // COMPACT HEADER
  //                   // ========================================
  //                   _buildHeader(),

  //                   const SizedBox(height: _headerFilterSpacing),

  //                   // ========================================
  //                   // EMPLOYEE FILTER
  //                   // ========================================
  //                   EmployeeOutputFilter(
  //                     employeeController: employeeController,
  //                     employeeId: employeeId,
  //                     fromDate: fromDate,
  //                     toDate: toDate,
  //                     expanded: showFilters,
  //                     employees: state.employees,
  //                     employeeLoading: state.employeeLoading,

  //                     onExpandChanged: () {
  //                       setState(() {
  //                         showFilters = !showFilters;
  //                       });
  //                     },

  //                     onEmployeeChanged: _searchEmployee,
  //                     onEmployeeSelected: _selectEmployee,
  //                     onFromDateTap: _selectFromDate,
  //                     onToDateTap: _selectToDate,
  //                     onReset: _resetFilters,
  //                     onSearch: _searchReport,
  //                   ),


  //                   // ========================================
  //                   // NEW: RECENT SEARCHES
  //                   // ========================================
  //                   _buildRecentSearches(),
  //                   const SizedBox(
  //                     height: _filterContentSpacing,
  //                   ),

  //                   const SizedBox(height: _filterContentSpacing),

  //                   // ========================================
  //                   // LOADING
  //                   // ========================================
  //                   if (state.status == EmployeeOutputStatus.loading)
  //                     _buildLoading()
  //                   // ========================================
  //                   // ERROR
  //                   // ========================================
  //                   else if (state.status == EmployeeOutputStatus.failure)
  //                     EmployeeOutputEmpty(
  //                       icon: Icons.error_outline_rounded,
  //                       title: 'Unable to load report',
  //                       subtitle: state.errorMessage ?? 'Please try again',
  //                     )
  //                   // ========================================
  //                   // EMPTY
  //                   // ========================================
  //                   else if (state.reports.isEmpty)
  //                     const EmployeeOutputEmpty(
  //                       icon: Icons.analytics_outlined,
  //                       title: 'No Output Found',
  //                       subtitle:
  //                           'No employee output records found for the selected filters.',
  //                     )
  //                   // ========================================
  //                   // REPORT DATA
  //                   // ========================================
  //                   else ...[
  //                     // ======================================
  //                     // STATISTICS
  //                     // ======================================
  //                     EmployeeOutputStatistics(reports: state.reports),

  //                     const SizedBox(height: _statisticsTitleSpacing),

  //                     // ======================================
  //                     // COMPACT SECTION TITLE
  //                     // ======================================
  //                     _buildReportTitle(state.reports.length),

  //                     const SizedBox(height: _titleTableSpacing),

  //                     // ======================================
  //                     // EMPLOYEE REPORT TABLE
  //                     // ======================================
  //                     EmployeeOutputCard(
  //                       reports: state.reports,
  //                       onEmployeeTap: _openEmployeeDetails,
  //                     ),
  //                   ],
  //                 ],
  //               ),
  //             );
  //           },
  //         ),
  //       ),
  //     ),
  //   );
  // }


@override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: context.backgroundColor,

    // ==========================================
    // APP BAR
    // ==========================================

    appBar: CustomAppBar(
      title: 'Employee Output Report',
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

      showBackButton: true,
      onBackTap: () => context.go(AppRouter.home),
    ),

    // ==========================================
    // BODY
    // ==========================================

    body: BlocListener<EmployeeOutputBloc, EmployeeOutputState>(
      listener: (context, state) {
        if (state.status == EmployeeOutputStatus.failure) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.errorMessage ?? 'Something went wrong',
                style: AppTextStyles.body,
              ),

              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },

      child: RefreshIndicator(
        onRefresh: _refreshReport,

        child: BlocBuilder<EmployeeOutputBloc, EmployeeOutputState>(
          builder: (context, state) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),

              padding: const EdgeInsets.fromLTRB(
                _pageHorizontalPadding,
                _pageTopPadding,
                _pageHorizontalPadding,
                _pageBottomPadding,
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  // ==================================
                  // HEADER
                  // ==================================

                  _buildHeader(),

                  const SizedBox(
                    height: _headerFilterSpacing,
                  ),

                  // ==================================
                  // NEW FILTER WITH MICROPHONE
                  // ==================================

                    _buildEmployeeFilter(state),

                    const SizedBox(
                      height: _filterContentSpacing,
                    ),

                  // ==================================
                  // LOADING
                  // ==================================

                  if (state.status ==
                      EmployeeOutputStatus.loading)
                    _buildLoading()

                  // ==================================
                  // ERROR
                  // ==================================

                  else if (state.status ==
                      EmployeeOutputStatus.failure)
                    EmployeeOutputEmpty(
                      icon: Icons.error_outline_rounded,
                      title: 'Unable to load report',
                      subtitle: state.errorMessage ??
                          'Please try again',
                    )

                  // ==================================
                  // EMPTY
                  // ==================================

                  else if (state.reports.isEmpty)
                    const EmployeeOutputEmpty(
                      icon: Icons.analytics_outlined,
                      title: 'No Output Found',

                      subtitle:
                          'No employee output records found '
                          'for the selected filters.',
                    )

                  // ==================================
                  // REPORT DATA
                  // ==================================

                  else ...[

                    EmployeeOutputStatistics(
                      reports: state.reports,
                    ),

                    const SizedBox(
                      height: _statisticsTitleSpacing,
                    ),

                    _buildReportTitle(
                      state.reports.length,
                    ),

                    const SizedBox(
                      height: _titleTableSpacing,
                    ),

                    EmployeeOutputCard(
                      reports: state.reports,
                      onEmployeeTap: _openEmployeeDetails,
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}


  // ============================================================
  // COMPACT HEADER
  // ============================================================

  Widget _buildHeader() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),

      decoration: BoxDecoration(
        color: context.primaryColor,
        borderRadius: BorderRadius.circular(12),
      ),

      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,

            decoration: BoxDecoration(
              color: context.onPrimaryColor.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(10),
            ),

            child: Icon(
              Icons.bar_chart_rounded,
              color: context.onPrimaryColor,
              size: 21,
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,

              children: [
                Text(
                  'Employee Output',
                  style: AppTextStyles.cardTitle.copyWith(
                    color: context.onPrimaryColor,
                  ),
                ),

                SizedBox(height: 2),

                Text(
                  'Track employee visits and productivity',
                  style: AppTextStyles.helperText.copyWith(
                    color: context.onPrimaryColor.withValues(alpha: 0.7),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COMPACT REPORT TITLE
  // ============================================================

  Widget _buildReportTitle(int employeeCount) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),

      child: Row(
        children: [
          Expanded(
            child: Text(
              'Employee Output',
              style: AppTextStyles.listTitle.copyWith(
                color: context.cardTextColor,
              ),
            ),
          ),

          Text(
            '$employeeCount Employees',
            style: AppTextStyles.labelSmall.copyWith(
              color: context.secondaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COMPACT LOADING
  // ============================================================

  Widget _buildLoading() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 35),

      child: Center(
        child: SizedBox(
          width: 26,
          height: 26,

          child: CircularProgressIndicator(
            strokeWidth: 2.6,
            color: context.primaryColor,
          ),
        ),
      ),
    );
  }
}
