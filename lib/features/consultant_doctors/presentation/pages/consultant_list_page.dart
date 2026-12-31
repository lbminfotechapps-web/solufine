import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:url_launcher/url_launcher.dart';

import 'package:solufine/core/router/app_router.dart';
import 'package:solufine/core/secure_storage/secure_storage.dart';
import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';

import '../../domain/entities/consultant_doctor.dart';
import '../bloc/consultant_bloc.dart';

class ConsultantListPage extends StatefulWidget {
  const ConsultantListPage({super.key});

  @override
  State<ConsultantListPage> createState() => _ConsultantListPageState();
}

class _ConsultantListPageState extends State<ConsultantListPage> {
  final TextEditingController _searchController = TextEditingController();


  //======================For text to speech==========================================
  
    final stt.SpeechToText _speech = stt.SpeechToText();
    bool _isListening = false;
    bool _voiceBusy = false;
    Timer? _speechTimer;

  //================================End===================================================

  // ==================Recent search item ==============================================
   final FocusNode _searchFocusNode = FocusNode();

List<String> _recentSearches = [];

static const int _maxRecentSearches = 10;

String get _recentSearchKey =>
    'consultant_recent_searches_$_userId';

// bool get _showRecentSearches =>
//     _searchFocusNode.hasFocus &&
//     _filteredRecentSearches.isNotEmpty;



    bool get _showRecentSearches =>
    _searchFocusNode.hasFocus &&
    _searchController.text.trim().isEmpty &&
    _recentSearches.isNotEmpty;

List<String> get _filteredRecentSearches {
  final query = _searchController.text.trim().toLowerCase();

  if (query.isEmpty) {
    return _recentSearches;
  }

  return _recentSearches.where((search) {
    return search.toLowerCase().contains(query);
  }).toList();
}

  //==================================End==================================================

  String _userId = '';
  String _pageError = '';
  bool _initializing = true;

  bool get _isSearching => _searchController.text.trim().isNotEmpty;

  // ========================================================
  // INIT
  // ========================================================

@override
void initState() {
  super.initState();

  _searchController.addListener(_onSearchChanged);

  _searchFocusNode.addListener(_onSearchFocusChanged);

  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) {
      _initializeList();
    }
  });
}

void _onSearchFocusChanged() {
  if (mounted) {
    setState(() {});
  }
}


  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  // @override
  // void dispose() {
  //   _searchController.removeListener(_onSearchChanged);
  //   _searchController.dispose();
  //   super.dispose();
  // }


  @override
void dispose() {
  _speechTimer?.cancel();
  _speech.cancel();

  _searchController.removeListener(_onSearchChanged);
  _searchFocusNode.removeListener(_onSearchFocusChanged);
  _searchController.dispose();
  _searchFocusNode.dispose();

  super.dispose();
}

//======================For text to speech===============================================

Future<void> _toggleVoiceSearch() async {
  if (_voiceBusy) return;

  setState(() {
    _voiceBusy = true;
  });

  try {
    // Stop listening when microphone is clicked again.
    if (_isListening || _speech.isListening) {
      await _speech.stop();
      return;
    }

    // Hide keyboard and recent search list.
    _searchFocusNode.unfocus();

    // Initialize speech recognition.
    final available = await _speech.initialize(
      options: [
        stt.SpeechToText.androidNoBluetooth,
      ],
    );

    if (!mounted) return;

    if (!available) {
      _showVoiceSearchMessage(
        'Speech recognition unavailable. '
        'Please check microphone permission.',
      );
      return;
    }

    // Start speech recognition.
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
        if (!mounted) return;

        final recognizedText =
            result.recognizedWords.trim();

        if (recognizedText.isEmpty) return;

        // Automatically update existing search controller.
        _searchController.value = TextEditingValue(
          text: recognizedText,
          selection: TextSelection.collapsed(
            offset: recognizedText.length,
          ),
        );
      },
    );

    if (!mounted) {
      await _speech.cancel();
      return;
    }

    _monitorSpeechStatus();

  } catch (error) {
    _showVoiceSearchMessage(
      'Unable to start voice search.',
    );

    debugPrint('Voice search error: $error');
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

void _showVoiceSearchMessage(String message) {
  if (!mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
    ),
  );
}

//======================End===============================================

//======================For recent serach===============================================

Future<void> _loadRecentSearches() async {
  if (_userId.isEmpty || _userId == '0') return;

  try {
    final prefs = await SharedPreferences.getInstance();

    final searches =
        prefs.getStringList(_recentSearchKey) ?? [];

    if (!mounted) return;

    setState(() {
      _recentSearches =
          searches.take(_maxRecentSearches).toList();
    });
  } catch (error) {
    debugPrint('Load recent searches error: $error');
  }
}




Future<void> _saveRecentSearches() async {
  if (_userId.isEmpty || _userId == '0') return;

  final key = _recentSearchKey;
  final searches = List<String>.from(_recentSearches);

  try {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(key, searches);
  } catch (error) {
    debugPrint('Save recent searches error: $error');
  }
}

Future<void> _addRecentSearch(String value) async {
  final search = value.trim();

  if (!mounted ||
      search.isEmpty ||
      _userId.isEmpty ||
      _userId == '0') {
    return;
  }

  setState(() {
    // Remove duplicate doctor names.
    _recentSearches.removeWhere(
      (item) =>
          item.toLowerCase() == search.toLowerCase(),
    );

    // Latest doctor name at first position.
    _recentSearches.insert(0, search);

    // Keep only latest 10 searches.
    if (_recentSearches.length > _maxRecentSearches) {
      _recentSearches = _recentSearches
          .take(_maxRecentSearches)
          .toList();
    }
  });

  await _saveRecentSearches();
}

Future<void> _deleteRecentSearch(String search) async {
  if (!mounted) return;

  setState(() {
    _recentSearches.removeWhere(
      (item) =>
          item.toLowerCase() == search.toLowerCase(),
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

Future<void> _selectRecentSearch(String search) async {
  if (!mounted) return;

  _searchController.value = TextEditingValue(
    text: search,
    selection: TextSelection.collapsed(
      offset: search.length,
    ),
  );

  _searchFocusNode.unfocus();

  await _addRecentSearch(search);
}

Future<void> _submitSearch(String value) async {
  final search = value.trim();

  if (search.isEmpty) return;

  _searchFocusNode.unfocus();

  await _addRecentSearch(search);
}

Future<void> _saveCurrentSearch(
  ConsultantDoctor doctor,
) async {
  if (!mounted) return;

  final doctorName = doctor.doctorName.trim();

  _searchFocusNode.unfocus();

  if (doctorName.isEmpty) return;

  await _addRecentSearch(doctorName);
}



//=================================End===============================================================

  // ========================================================
  // FETCH LOGGED IN USER ID
  // ========================================================

  Future<String> _getUserId() async {
    final userData = await SecureStorage.instance.getUserData();

    return (userData?['user_id'] ?? userData?['userId'] ?? '')
        .toString()
        .trim();
  }

  // ========================================================
  // INITIAL LOAD
  // ========================================================


Future<void> _initializeList() async {
  if (!mounted) return;

  setState(() {
    _initializing = true;
    _pageError = '';
  });

  try {
    final userId = await _getUserId();

    if (!mounted) return;

    if (userId.isEmpty || userId == '0') {
      setState(() {
        _initializing = false;
        _pageError = 'Please log in again.';
        _recentSearches.clear();
        _userId = '';
      });

      return;
    }

    _userId = userId;

    debugPrint('CONSULTANT USER ID: $_userId');

    // NEW: Load saved recent searches.
    await _loadRecentSearches();

    if (!mounted) return;

    setState(() {
      _initializing = false;
    });

    context.read<ConsultantBloc>().add(
      LoadConsultants(userId: _userId),
    );
  } catch (error) {
    if (!mounted) return;

    setState(() {
      _initializing = false;
      _pageError = error.toString();
    });
  }
}



  // ========================================================
  // REFRESH
  // ========================================================

  void _refreshList() {
    if (_userId.isEmpty) {
      _initializeList();
      return;
    }

    context.read<ConsultantBloc>().add(LoadConsultants(userId: _userId));
  }

  Future<void> _pullToRefresh() async {
    if (_userId.isEmpty) {
      await _initializeList();
      return;
    }

    final bloc = context.read<ConsultantBloc>();

    final nextResult = bloc.stream.firstWhere(
      (state) =>
          state.status == ConsultantStatus.success ||
          state.status == ConsultantStatus.failure,
    );

    bloc.add(LoadConsultants(userId: _userId));

    await nextResult;
  }

  // ========================================================
  // ADD NAVIGATION
  // ========================================================

  Future<void> _openForm() async {
    try {
      final saved = await context.pushNamed<bool>('consultantDoctorForm');

      if (!mounted) return;

      if (saved == true) {
        _refreshList();
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to open Consultant Form: $error')),
      );
    }
  }

  // ========================================================
  // CLIENT-SIDE SEARCH OVER API RESULTS
  // ========================================================

  List<ConsultantDoctor> _filterDoctors(List<ConsultantDoctor> doctors) {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return doctors;

    return doctors.where((doctor) {
      final searchable = [
        doctor.doctorName,
        doctor.ownerName,
        doctor.mobile,
        doctor.address,
        doctor.stateName,
        doctor.districtName,
        doctor.talukaName,
        doctor.remark,
      ].join(' ').toLowerCase();

      return searchable.contains(query);
    }).toList();
  }

  String _initials(String name) {
    final words = name
        .replaceFirst(RegExp(r'^(dr\.?|doctor)\s+', caseSensitive: false), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.isEmpty) return 'DR';

    if (words.length == 1) {
      final word = words.first;

      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }

    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }

  // ========================================================
  // HEADER
  // ========================================================

  // Widget _buildHeader(int count) {
  //   final primary = context.appPrimary;

  //   return Container(
  //     padding: const EdgeInsets.all(14),
  //     decoration: BoxDecoration(
  //       color: primary.withValues(alpha: 0.08),
  //       borderRadius: BorderRadius.circular(15),
  //       border: Border.all(color: primary.withValues(alpha: 0.15)),
  //     ),
  //     child: Row(
  //       children: [
  //         Container(
  //           height: 44,
  //           width: 44,
  //           alignment: Alignment.center,
  //           decoration: BoxDecoration(
  //             color: primary.withValues(alpha: 0.12),
  //             borderRadius: BorderRadius.circular(12),
  //           ),
  //           child: Icon(
  //             Icons.medical_services_outlined,
  //             color: primary,
  //             size: 23,
  //           ),
  //         ),
  //         const SizedBox(width: 11),
  //         Expanded(
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Text(
  //                 'Doctor Network',
  //                 style: TextStyle(
  //                   color: context.appText,
  //                   fontSize: 16,
  //                   fontWeight: FontWeight.w800,
  //                 ),
  //               ),
  //               const SizedBox(height: 3),
  //               Text(
  //                 'Consultants from server',
  //                 style: TextStyle(color: context.appSubText, fontSize: 11),
  //               ),
  //             ],
  //           ),
  //         ),
  //         Container(
  //           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
  //           decoration: BoxDecoration(
  //             color: context.appCard,
  //             borderRadius: BorderRadius.circular(10),
  //             border: Border.all(color: context.appBorder),
  //           ),
  //           child: Column(
  //             children: [
  //               Text(
  //                 '$count',
  //                 style: TextStyle(
  //                   color: primary,
  //                   fontSize: 18,
  //                   fontWeight: FontWeight.w800,
  //                 ),
  //               ),
  //               Text(
  //                 'Total',
  //                 style: TextStyle(color: context.appSubText, fontSize: 10),
  //               ),
  //             ],
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // ========================================================
  // SEARCH
  // ========================================================



// Widget _buildSearchBar() {
//   final primary = context.appPrimary;
//   final hasFocus = _searchFocusNode.hasFocus;

//   return AnimatedContainer(
//     duration: const Duration(milliseconds: 180),
//     height: 48,
//     decoration: BoxDecoration(
//       color: context.appInputBackground,
//       borderRadius: BorderRadius.circular(12),
//       border: Border.all(
//         color: hasFocus
//             ? primary.withValues(alpha: 0.7)
//             : context.appBorder,
//         width: hasFocus ? 1.3 : 1,
//       ),
//     ),
//     child: TextField(
//       controller: _searchController,
//       focusNode: _searchFocusNode,
//       textInputAction: TextInputAction.search,
//       onSubmitted: _submitSearch,

//       style: TextStyle(
//         color: context.appInputText,
//         fontSize: 13,
//         fontWeight: FontWeight.w500,
//       ),

//       decoration: InputDecoration(
//         hintText: 'Search doctor, owner, mobile...',
//         hintStyle: TextStyle(
//           color: context.appSubText,
//           fontSize: 12,
//         ),

//         prefixIcon: Icon(
//           Icons.search_rounded,
//           color: primary,
//           size: 22,
//         ),

//         suffixIcon: _isSearching
//             ? IconButton(
//                 tooltip: 'Clear Search',
//                 onPressed: () {
//                   _searchController.clear();
//                   _searchFocusNode.requestFocus();
//                 },
//                 icon: Icon(
//                   Icons.close_rounded,
//                   color: context.appSubText,
//                   size: 19,
//                 ),
//               )
//             : null,

//         border: InputBorder.none,
//         enabledBorder: InputBorder.none,
//         focusedBorder: InputBorder.none,
//         isDense: true,

//         contentPadding: const EdgeInsets.symmetric(
//           vertical: 14,
//         ),
//       ),
//     ),
//   );
// }



Widget _buildSearchBar() {
  final primary = context.appPrimary;
  final hasFocus = _searchFocusNode.hasFocus;

  final micColor = _isListening
      ? Colors.red
      : primary;

  return AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    height: 48,

    decoration: BoxDecoration(
      color: context.appInputBackground,
      borderRadius: BorderRadius.circular(12),

      border: Border.all(
        color: _isListening
            ? Colors.red.withValues(alpha: 0.7)
            : hasFocus
                ? primary.withValues(alpha: 0.7)
                : context.appBorder,

        width: hasFocus || _isListening ? 1.3 : 1,
      ),
    ),

    child: TextField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      textInputAction: TextInputAction.search,
      onSubmitted: _submitSearch,
      readOnly: _isListening,

      style: TextStyle(
        color: context.appInputText,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),

      decoration: InputDecoration(

        hintText: _isListening
            ? 'Listening...'
            : 'Search doctor, owner, mobile...',

        hintStyle: TextStyle(
          color: _isListening
              ? Colors.red
              : context.appSubText,
          fontSize: 12,
        ),

        // SEARCH ICON
        prefixIcon: Icon(
          Icons.search_rounded,
          color: primary,
          size: 22,
        ),

        // CLEAR BUTTON + MICROPHONE BUTTON
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [

            // CLEAR SEARCH
            if (_isSearching && !_isListening)
              IconButton(
                tooltip: 'Clear Search',
                visualDensity: VisualDensity.compact,

                onPressed: () {
                  _searchController.clear();
                  _searchFocusNode.requestFocus();
                },

                icon: Icon(
                  Icons.close_rounded,
                  color: context.appSubText,
                  size: 19,
                ),
              ),

            // VERTICAL DIVIDER
            Container(
              height: 22,
              width: 1,
              color: context.appBorder,
            ),

            // MICROPHONE BUTTON
            IconButton(
              tooltip: _isListening
                  ? 'Stop Listening'
                  : 'Voice Search',

              onPressed: _voiceBusy
                  ? null
                  : _toggleVoiceSearch,

              icon: AnimatedContainer(
                duration: const Duration(
                  milliseconds: 200,
                ),

                padding: const EdgeInsets.all(6),

                decoration: BoxDecoration(
                  color: micColor.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),

                child: _voiceBusy
                    ? SizedBox(
                        height: 18,
                        width: 18,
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



  // ========================================================
  // CONSULTANT CARD
  // ========================================================

  Future<void> _dialNumber(String mobile) async {
    final number = mobile.trim().replaceAll(RegExp(r'[^0-9+]'), '');
    if (number.isEmpty) return;
    try {
      final opened = await launchUrl(Uri(scheme: 'tel', path: number));
      if (opened || !mounted) return;
    } catch (_) {
      if (!mounted) return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unable to open the phone dialer.')),
    );
  }


//=================recent serach============================================


Widget _buildRecentSearches() {
  final searches = _recentSearches;
  final primary = context.appPrimary;
  final isDark =
      Theme.of(context).brightness == Brightness.dark;

  if (!_showRecentSearches) {
    return const SizedBox.shrink();
  }

  return AnimatedContainer(
    duration: const Duration(milliseconds: 250),
    width: double.infinity,
    
    // margin: const EdgeInsets.only(top: 5, bottom: 5),
    // padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),

    margin: const EdgeInsets.only(top:5, bottom: 5),
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),

    decoration: BoxDecoration(
      color: isDark
          ? const Color(0xFF252936)
          : const Color(0xFFF5F8FF),

      borderRadius: BorderRadius.circular(16),

      border: Border.all(
        color: isDark
            ? primary.withValues(alpha: 0.35)
            : primary.withValues(alpha: 0.20),
        width: 1,
      ),

      boxShadow: [
        BoxShadow(
          color: isDark
              ? Colors.black.withValues(alpha: 0.15)
              : primary.withValues(alpha: 0.06),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),

    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [

        // HEADER
        Row(
          children: [
           
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent Searches',
                    style: TextStyle(
                      color: context.appText,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  // const SizedBox(height: 2),

                  // Text(
                  //   '${searches.length} recent searches',
                  //   style: TextStyle(
                  //     color: context.appSubText,
                  //     fontSize: 10,
                  //   ),
                  // ),
                ],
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

        // const SizedBox(height: 12),

        // // DIVIDER
        // Container(
        //   height: 1,
        //   color: isDark
        //       ? Colors.white.withValues(alpha: 0.08)
        //       : primary.withValues(alpha: 0.10),
        // ),

        // const SizedBox(height: 12),

        // RECENT SEARCH ITEMS
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.sizeOf(context).height * 0.25,
          ),

          child: SingleChildScrollView(
            child: Wrap(
              spacing: 7,
              runSpacing: 8,
              children: searches.map((search) {
                return _buildRecentSearchItem(search);
              }).toList(),
            ),
          ),
        ),
      ],
    ),
  );
}


Widget _buildRecentSearchItem(String search) {
  final primary = context.appPrimary;

  return Material(
    color: primary.withValues(alpha: 0.08),
    borderRadius: BorderRadius.circular(30),

    child: InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: () => _selectRecentSearch(search),

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(maxWidth: 280),

      //  padding: const EdgeInsets.fromLTRB(12, 5, 5, 5),

        padding: const EdgeInsets.fromLTRB(7, 2, 3, 2),

        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: primary.withValues(alpha: 0.25),
          ),
        ),

        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                search,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.appText,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(width: 6),

            Tooltip(
              message: 'Remove $search',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _deleteRecentSearch(search),

                child: Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    color: primary,
                    size: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}


//==========================End===================================================


Widget _buildConsultantCard(ConsultantDoctor doctor) {
  final primary = context.appPrimary;

  final location = [
    doctor.talukaName,
    doctor.districtName,
    doctor.stateName,
  ].where((text) => text.trim().isNotEmpty).join(', ');

  return Material(
    color: context.appCard,
    borderRadius: BorderRadius.circular(14),

    child: InkWell(
      borderRadius: BorderRadius.circular(14),

      // SAVE COMPLETE DOCTOR NAME ON CARD CLICK

      onTap: () async {
        await _saveCurrentSearch(doctor);
      },

      child: Container(
        padding: const EdgeInsets.all(12),

        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: context.appBorder,
          ),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ==========================================
            // DOCTOR NAME AND OWNER
            // ==========================================

            Row(
              children: [

                Container(
                  height: 45,
                  width: 45,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _initials(doctor.doctorName),
                    style: TextStyle(
                      color: primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [

                      Text(
                        doctor.doctorName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.appText,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        'Owner: ${doctor.ownerName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.appSubText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Divider(
              height: 1,
              color: context.appBorder,
            ),

            const SizedBox(height: 9),

            // ==========================================
            // MOBILE AND LOCATION
            // ==========================================

            Row(
              children: [

                Semantics(
                  button: true,
                  label: 'Call ${doctor.mobile}',

                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),

                    onTap: doctor.mobile.trim().isEmpty
                        ? null
                        : () async {

                            // SAVE DOCTOR NAME
                            await _saveCurrentSearch(doctor);

                            if (!mounted) return;

                            // OPEN PHONE DIALER
                            await _dialNumber(doctor.mobile);
                          },

                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [

                          Icon(
                            Icons.phone_outlined,
                            color: primary,
                            size: 14,
                          ),

                          const SizedBox(width: 5),

                          Text(
                            doctor.mobile,
                            style: TextStyle(
                              color: primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              decoration:
                                  TextDecoration.underline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Row(
                    mainAxisAlignment:
                        MainAxisAlignment.end,
                    children: [

                      Icon(
                        Icons.location_on_outlined,
                        color: primary,
                        size: 14,
                      ),

                      const SizedBox(width: 4),

                      Flexible(
                        child: Text(
                          location.isEmpty
                              ? 'Location not set'
                              : location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            color: context.appSubText,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // ==========================================
            // REMARK
            // ==========================================

            if (doctor.remark.trim().isNotEmpty) ...[

              const SizedBox(height: 9),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(9),
                ),

                child: Text(
                  doctor.remark,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.appSubText,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ],
        ), // Column
      ), // Container
    ), // InkWell
  ); // Material
}

  // ========================================================
  // MESSAGE / EMPTY / ERROR
  // ========================================================

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onAction,
    String actionLabel = 'Refresh',
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: context.appPrimary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.appText,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.appSubText, fontSize: 12),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }

  // ========================================================
  // CONTENT
  // ========================================================


  // Widget _buildContent(ConsultantState state) {
  //   final doctors = state.doctors;
  //   final filteredDoctors = _filterDoctors(doctors);

  //   final loading =
  //       _initializing ||
  //       state.status == ConsultantStatus.initial ||
  //       state.status == ConsultantStatus.loading;

  //   return Column(
  //     children: [
  //       Padding(
  //         padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
  //         child: Column(
  //           children: [
  //             // _buildHeader(doctors.length),
  //             // const SizedBox(height: 11),
  //             // _buildSearchBar(),
  //             // const SizedBox(height: 8),
  //             // Row(


  //             const SizedBox(height: 11),
  //                 _buildSearchBar(),
  //                 // NEW: Recent search history.
  //                 _buildRecentSearches(),

  //                 const SizedBox(height: 8),
  //                 Row(
  //               children: [
  //                Text(
  //                   _isSearching
  //                       ? 'Search Results'
  //                       : 'All Consultants',
  //                   style: TextStyle(
  //                     color: context.appText,
  //                     fontSize: 14,
  //                     fontWeight: FontWeight.w800,
  //                   ),
  //                 ),
  //                 const SizedBox(width: 8),
  //                 Text(
  //                   '${filteredDoctors.length}',
  //                   style: TextStyle(
  //                     color: context.appPrimary,
  //                     fontSize: 12,
  //                     fontWeight: FontWeight.w800,
  //                   ),
  //                 ),
  //                 const Spacer(),
  //                 IconButton(
  //                   tooltip: 'Refresh Consultants',
  //                   onPressed: _refreshList,
  //                   icon: Icon(
  //                     Icons.refresh_rounded,
  //                     color: context.appPrimary,
  //                   ),
  //                 ),
  //               ],
  //             ),
  //           ],
  //         ),
  //       ),
  //       Expanded(
  //         child: _pageError.isNotEmpty
  //             ? _buildMessage(
  //                 icon: Icons.error_outline_rounded,
  //                 title: 'Unable to load consultants',
  //                 description: _pageError,
  //                 onAction: _initializeList,
  //                 actionLabel: 'Try Again',
  //               )
  //             : loading
  //             ? Center(
  //                 child: CircularProgressIndicator(color: context.appPrimary),
  //               )
  //             : state.status == ConsultantStatus.failure
  //             ? _buildMessage(
  //                 icon: Icons.cloud_off_rounded,
  //                 title: 'Doctor API Error',
  //                 description: state.message,
  //                 onAction: _refreshList,
  //                 actionLabel: 'Try Again',
  //               )
  //             : filteredDoctors.isEmpty
  //             ? _buildMessage(
  //                 icon: _isSearching
  //                     ? Icons.search_off_rounded
  //                     : Icons.medical_services_outlined,
  //                 title: _isSearching
  //                     ? 'No Matching Consultants'
  //                     : 'No Consultants Found',
  //                 description: _isSearching
  //                     ? 'Try a different search.'
  //                     : 'No records returned by the server.',
  //                 onAction: _isSearching
  //                     ? _searchController.clear
  //                     : _refreshList,
  //                 actionLabel: _isSearching ? 'Clear Search' : 'Refresh',
  //               )
  //             : RefreshIndicator(
  //                 color: context.appPrimary,
  //                 onRefresh: _pullToRefresh,
  //                 child: ListView.separated(
  //                   physics: const AlwaysScrollableScrollPhysics(),
  //                   keyboardDismissBehavior:
  //                       ScrollViewKeyboardDismissBehavior.onDrag,
  //                   padding: const EdgeInsets.fromLTRB(14, 2, 14, 16),
  //                   itemCount: filteredDoctors.length,
  //                   separatorBuilder: (_, _) => const SizedBox(height: 9),
  //                   itemBuilder: (context, index) {
  //                     return _buildConsultantCard(filteredDoctors[index]);
  //                   },
  //                 ),
  //               ),
  //       ),
  //     ],
  //   );
  // }







Widget _buildContent(ConsultantState state) {
  final doctors = state.doctors;
  final filteredDoctors = _filterDoctors(doctors);

  final loading =
      _initializing ||
      state.status == ConsultantStatus.initial ||
      state.status == ConsultantStatus.loading;

  return Column(
    children: [

      // ==========================================
      // SEARCH AND RECENT SEARCH HEADER
      // ==========================================

      Padding(
        padding: const EdgeInsets.fromLTRB(
          14, 10, 14, 6,
        ),
        child: Column(
          children: [

            _buildSearchBar(),

            _buildRecentSearches(),

      
            _buildResultHeader(
              filteredDoctors.length,
            ),
          ],
        ),
      ),

      // ==========================================
      // DOCTOR LIST
      // ==========================================

      Expanded(
        child: _pageError.isNotEmpty

            ? _buildMessage(
                icon: Icons.error_outline_rounded,
                title: 'Unable to load consultants',
                description: _pageError,
                onAction: _initializeList,
                actionLabel: 'Try Again',
              )

            : loading

                ? Center(
                    child: CircularProgressIndicator(
                      color: context.appPrimary,
                    ),
                  )

                : state.status == ConsultantStatus.failure

                    ? _buildMessage(
                        icon: Icons.cloud_off_rounded,
                        title: 'Doctor API Error',
                        description: state.message,
                        onAction: _refreshList,
                        actionLabel: 'Try Again',
                      )

                    : filteredDoctors.isEmpty

                        ? _buildMessage(
                            icon: _isSearching
                                ? Icons.search_off_rounded
                                : Icons.medical_services_outlined,

                            title: _isSearching
                                ? 'No Matching Consultants'
                                : 'No Consultants Found',

                            description: _isSearching
                                ? 'Try a different search.'
                                : 'No records returned by the server.',

                            onAction: _isSearching
                                ? _searchController.clear
                                : _refreshList,

                            actionLabel: _isSearching
                                ? 'Clear Search'
                                : 'Refresh',
                          )

                        : RefreshIndicator(
                            color: context.appPrimary,
                            onRefresh: _pullToRefresh,

                            child: ListView.separated(
                              physics:
                                  const AlwaysScrollableScrollPhysics(),

                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior
                                      .onDrag,

                              padding:
                                  const EdgeInsets.fromLTRB(
                                14, 2, 14, 16,
                              ),

                              itemCount:
                                  filteredDoctors.length,

                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 9),

                              itemBuilder: (context, index) {
                                final doctor =
                                    filteredDoctors[index];

                                return _buildConsultantCard(
                                  doctor,
                                );
                              },
                            ),
                          ),
      ),
    ],
  );
}

Widget _buildResultHeader(int count) {
  final primary = context.appPrimary;

  return Row(
    children: [

      Text(
        _isSearching
            ? 'Search Results'
            : 'All Consultants',
        style: TextStyle(
          color: context.appText,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),

      const SizedBox(width: 8),

      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 9,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '$count',
          style: TextStyle(
            color: primary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      const Spacer(),

      IconButton(
        tooltip: 'Refresh Consultants',
        onPressed: _refreshList,
        icon: Icon(
          Icons.refresh_rounded,
          color: primary,
          size: 21,
        ),
      ),
    ],
  );
}


  // ========================================================
  // BOTTOM ADD BUTTON
  // ========================================================

  Widget _buildBottomButton() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
        decoration: BoxDecoration(
          color: context.appCard,
          border: Border(top: BorderSide(color: context.appBorder)),
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: SizedBox(
              width: double.infinity,
              height: 47,
              child: ElevatedButton.icon(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text(
                  'Add Consultant Doctor',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ========================================================
  // BUILD
  // ========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: CustomAppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.go(AppRouter.home),
        ),
        title: 'Consultant Doctors',
        showBackButton: true,
        onBackTap: () => context.go(AppRouter.home),
        actionIcon: Icons.refresh_rounded,
        onActionIconTap: _refreshList,
      ),

      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: BlocBuilder<ConsultantBloc, ConsultantState>(
              builder: (context, state) {
                return _buildContent(state);
              },
            ),
          ),
        ),
      ),
    //  bottomNavigationBar: _buildBottomButton(),

      bottomNavigationBar:MediaQuery.viewInsetsOf(context).bottom > 0
        ? null
        : _buildBottomButton(),
    );
  }
}
