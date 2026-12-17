import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:solufine/core/secure_storage/secure_storage.dart';
import 'package:solufine/core/utility/location_util.dart';

import 'package:solufine/features/dealer/data/models/DealerListModel.dart';
import 'package:solufine/features/dealer/presentation/bloc/dealerlist_bloc.dart';
import 'package:solufine/features/dealer/presentation/bloc/dealerlist_event.dart';
import 'package:solufine/features/dealer/presentation/bloc/dealerlist_state.dart';

import 'dealer_caller_data.dart';

// ============================================================
// DEALER LOOKUP RESULT
// ============================================================

class DealerLookupResult {
  final DealerCallerData caller;

  final DealerListModel? dealer;

  const DealerLookupResult({
    required this.caller,
    this.dealer,
  });
}

// ============================================================
// DEALER CALLER LOOKUP SERVICE
// ============================================================

class DealerCallerLookup {
  final DealerListBloc Function() createBloc;

  final bool exactSearchVerified;

  DealerCallerLookup({
    required this.createBloc,
    this.exactSearchVerified = false,
  });

  // ==========================================================
  // SEARCH DEALER USING ACTUAL CALLER MOBILE NUMBER
  // ==========================================================

  Future<DealerLookupResult> searchDealer({
    required String mobile,
    required String direction,
    String latitude = '',
    String longitude = '',
  }) async {
    debugPrint(
      '========== DEALER CALLER LOOKUP ==========',
    );

    final normalizedMobile =
        normalizeDealerMobile(mobile);

    debugPrint(
      '[DEALER LOOKUP] Valid mobile: '
      '${normalizedMobile.isNotEmpty}',
    );

    debugPrint(
      '[DEALER LOOKUP] Direction: $direction',
    );

    // ========================================================
    // INVALID OR UNAVAILABLE MOBILE NUMBER
    // ========================================================

    if (normalizedMobile.isEmpty) {
      return DealerLookupResult(
        caller: DealerCallerData(
          status: DealerCallerStatus.numberUnavailable,

          mobile: '',

          direction: direction,

          message:
              'Caller mobile number is unavailable.',
        ),
      );
    }

    try {
      // ======================================================
      // GET CURRENT LOGGED-IN EMPLOYEE
      // ======================================================

      final userData =
          await SecureStorage.instance.getUserData();

      final userId =
          userData?['user_id']?.toString() ?? '';

      if (userId.isEmpty ||
          int.tryParse(userId) == null) {

        debugPrint(
          '[DEALER LOOKUP] Invalid employee ID',
        );

        return _failure(
          mobile: normalizedMobile,
          direction: direction,
          message: 'Employee session is unavailable.',
        );
      }

      debugPrint(
        '[DEALER LOOKUP] Employee session available',
      );

      // ======================================================
      // GET LOCATION IF NOT ALREADY PROVIDED
      // SAME AS EXISTING DEALER LIST SCREEN
      // ======================================================

      if (latitude.trim().isEmpty ||
          longitude.trim().isEmpty) {

        try {
          final position = await LocationUtil.instance
              .getCurrentLocation()
              .timeout(
                const Duration(seconds: 8),
              );

          if (position != null) {
            latitude = position.latitude.toString();

            longitude = position.longitude.toString();
          }

        } catch (error) {
          debugPrint(
            '[DEALER LOOKUP] Location unavailable: '
            '${error.runtimeType}',
          );
        }
      }

      debugPrint(
        '[DEALER LOOKUP] Location available: '
        '${latitude.isNotEmpty && longitude.isNotEmpty}',
      );

      // ======================================================
      // MOBILE SEARCH FORMATS
      //
      // Example:
      // 9876543210
      // +919876543210
      // 919876543210
      // ======================================================

      final searchNumbers = <String>[
        normalizedMobile,
        '+91$normalizedMobile',
        '91$normalizedMobile',
      ];

      // Remove duplicate dealer records using outlet ID.

      final Map<String, DealerListModel> matchedDealers = {};

      bool incompleteSearch = false;

      bool invalidMatchingRecord = false;

      // ======================================================
      // SEARCH SERVER DATABASE
      // ======================================================

      for (int i = 0; i < searchNumbers.length; i++) {

        final searchText = searchNumbers[i];

        debugPrint(
          '[DEALER LOOKUP] Search attempt: ${i + 1}',
        );

        // Verify that employee has not changed.

        if (!await _sameUser(userId)) {
          return _failure(
            mobile: normalizedMobile,
            direction: direction,
            message: 'Employee session changed.',
          );
        }

        List<DealerListModel> dealers;

        try {
          dealers = await _fetchDealers(
            userId: userId,

            latitude: latitude,

            longitude: longitude,

            searchText: searchText,
          );

        } catch (error) {

          incompleteSearch = true;

          debugPrint(
            '[DEALER LOOKUP] Search failed: '
            '${error.runtimeType}',
          );

          // Try the next mobile format.

          continue;
        }

        debugPrint(
          '[DEALER LOOKUP] API records: '
          '${dealers.length}',
        );

        // ====================================================
        // COMPARE BOTH DEALER MOBILE FIELDS
        // ====================================================

        for (final dealer in dealers) {

          final personMobile =
              normalizeDealerMobile(
                dealer.outletPersonMobile,
              );

          final outletMobile =
              normalizeDealerMobile(
                dealer.outletMobile,
              );

          final personMatched =
              personMobile.isNotEmpty &&
              personMobile == normalizedMobile;

          final outletMatched =
              outletMobile.isNotEmpty &&
              outletMobile == normalizedMobile;

          if (!personMatched && !outletMatched) {
            continue;
          }

          debugPrint(
            '[DEALER LOOKUP] Person mobile matched: '
            '$personMatched',
          );

          debugPrint(
            '[DEALER LOOKUP] Outlet mobile matched: '
            '$outletMatched',
          );

          // ================================================
          // UNIQUE DEALER ID
          // ================================================

          final dealerId =
              dealer.outletId.toString().trim();

          if (dealerId.isEmpty ||
              dealerId == '0' ||
              dealerId == 'null') {

            invalidMatchingRecord = true;

            debugPrint(
              '[DEALER LOOKUP] Matching record '
              'has invalid dealer ID',
            );

            continue;
          }

          matchedDealers[dealerId] = dealer;
        }

        debugPrint(
          '[DEALER LOOKUP] Unique matching records: '
          '${matchedDealers.length}',
        );

        // Stop additional format searches when a match
        // is available in the current API response.

        if (matchedDealers.isNotEmpty) {
          break;
        }
      }

      // ======================================================
      // VERIFY EMPLOYEE SESSION AGAIN
      // ======================================================

      if (!await _sameUser(userId)) {
        return _failure(
          mobile: normalizedMobile,
          direction: direction,
          message: 'Employee session changed.',
        );
      }

      // ======================================================
      // MULTIPLE DEALERS MATCH THE SAME MOBILE NUMBER
      // ======================================================

      if (matchedDealers.length > 1) {

        debugPrint(
          '[DEALER LOOKUP] Multiple matching dealers',
        );

        return DealerLookupResult(
          caller: DealerCallerData(
            status: DealerCallerStatus.multipleMatches,

            mobile: normalizedMobile,

            direction: direction,

            message:
                'Multiple dealers are registered with this '
                'mobile number. Please verify manually.',
          ),
        );
      }

      // ======================================================
      // MATCHING RECORD HAS INVALID DEALER ID
      // ======================================================

      if (invalidMatchingRecord) {
        return _failure(
          mobile: normalizedMobile,
          direction: direction,
          message:
              'A matching dealer record has an invalid ID. '
              'Please verify the dealer details.',
        );
      }

      // ======================================================
      // EXISTING REGISTERED DEALER FOUND
      // ======================================================

      if (matchedDealers.length == 1) {

        final dealer = matchedDealers.values.first;

        debugPrint(
          '[DEALER LOOKUP] REGISTERED DEALER FOUND',
        );

        debugPrint(
          '[DEALER LOOKUP] Result: registered',
        );

        debugPrint(
          '==========================================',
        );

        return DealerLookupResult(
          caller: DealerCallerData.fromDealer(
            dealer: dealer,

            mobile: normalizedMobile,

            direction: direction,
          ),

          dealer: dealer,
        );
      }

      // ======================================================
      // API FAILED OR SEARCH IS NOT VERIFIED
      //
      // Never display Register Dealer just because
      // the existing API returns no matching record.
      // ======================================================

      if (incompleteSearch || !exactSearchVerified) {

        debugPrint(
          '[DEALER LOOKUP] Unable to confirm '
          'unregistered dealer',
        );

        debugPrint(
          '[DEALER LOOKUP] Result: lookupFailed',
        );

        return _failure(
          mobile: normalizedMobile,

          direction: direction,

          message:
              'No matching dealer was returned. '
              'Please verify the mobile number or retry.',
        );
      }

      // ======================================================
      // CONFIRMED UNREGISTERED DEALER
      //
      // Execute only when the backend's complete
      // mobile-number search has been verified.
      // ======================================================

      debugPrint(
        '[DEALER LOOKUP] UNREGISTERED DEALER',
      );

      return DealerLookupResult(
        caller: DealerCallerData(
          status: DealerCallerStatus.unregistered,

          mobile: normalizedMobile,

          direction: direction,

          message:
              'This mobile number is not registered. '
              'You can register a new dealer.',
        ),
      );

    } catch (error, stackTrace) {

      debugPrint(
        '[DEALER LOOKUP] ERROR: ${error.runtimeType}',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      return _failure(
        mobile: normalizedMobile,

        direction: direction,

        message:
            'Unable to retrieve dealer information. '
            'Please try again.',
      );

    } finally {

      debugPrint(
        '========== DEALER LOOKUP END ==========',
      );
    }
  }

  // ==========================================================
  // FETCH DEALERS USING EXISTING DEALER LIST BLOC
  // ==========================================================

  Future<List<DealerListModel>> _fetchDealers({
    required String userId,
    required String latitude,
    required String longitude,
    required String searchText,
  }) async {

    // IMPORTANT:
    // A new BLoC must be created for each request.
    // Do not use the active Dealer List screen BLoC.

    final searchBloc = createBloc();

    try {

      debugPrint(
        '[DEALER API] Calling existing Dealer List API',
      );

      debugPrint(
        '[DEALER API] Search text length: '
        '${searchText.length}',
      );

      debugPrint('[DEALER API] Type: Dealer');

      debugPrint('[DEALER API] Start limit: 0');

      // ======================================================
      // LISTEN BEFORE ADDING EVENT
      // ======================================================

      final responseFuture = searchBloc.stream
          .where(
            (state) =>
                state.status ==
                    DealerListStatus.success ||
                state.status ==
                    DealerListStatus.failure,
          )
          .timeout(
            const Duration(seconds: 15),
          )
          .first;

      // ======================================================
      // EXISTING DEALER LIST EVENT
      // ======================================================

      searchBloc.add(
        DealerListEvent(
          user_id: userId,

          latitude: latitude,

          longitude: longitude,

          searchText: searchText,

          type: 'Dealer',

          startLimit: 0,
        ),
      );

      final state = await responseFuture;

      // ======================================================
      // API FAILURE
      // ======================================================

      if (state.status == DealerListStatus.failure) {

        debugPrint(
          '[DEALER API] Request failed',
        );

        throw StateError(
          'Dealer List API failed',
        );
      }

      // ======================================================
      // API SUCCESS
      // ======================================================

      final dealers = List<DealerListModel>.from(
        state.dealerList,
      );

      debugPrint(
        '[DEALER API] Response received',
      );

      debugPrint(
        '[DEALER API] Total records: ${dealers.length}',
      );

      return dealers;

    } finally {

      // Close only the independent lookup BLoC.

      await searchBloc.close();
    }
  }

  // ==========================================================
  // CHECK CURRENT EMPLOYEE SESSION
  // ==========================================================

  Future<bool> _sameUser(String expectedUserId) async {

    final userData =
        await SecureStorage.instance.getUserData();

    return userData?['user_id']?.toString() ==
        expectedUserId;
  }

  // ==========================================================
  // COMMON FAILURE RESULT
  // ==========================================================

  DealerLookupResult _failure({
    required String mobile,
    required String direction,
    required String message,
  }) {
    return DealerLookupResult(
      caller: DealerCallerData(
        status: DealerCallerStatus.lookupFailed,

        mobile: mobile,

        direction: direction,

        message: message,
      ),
    );
  }
}