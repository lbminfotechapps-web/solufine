import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'package:solufine/core/api_constant/api_client.dart';
import 'package:solufine/core/api_constant/dio_client.dart';

enum AutoLogoutResult { valid, revoked, unavailable }

class AutoLogoutService {
  final DioClient dioClient;

  AutoLogoutService(this.dioClient);

  // UPDATED
  static const bool sessionCheckEnabled = true;
  static const bool legacyStatusMeansRevoked = true;

  // ==========================================
  // GET FIREBASE TOKEN
  // ==========================================

  Future<String?> getFcmToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken().timeout(
        const Duration(seconds: 10),
      );

      debugPrint(
        'FCM TOKEN AVAILABLE: '
        '${token != null && token.isNotEmpty}',
      );

      return token;
    } catch (e) {
      debugPrint('FCM TOKEN ERROR: ${e.runtimeType}');

      return null;
    }
  }

  // ==========================================
  // CHECK AUTO LOGOUT
  // ==========================================

  Future<AutoLogoutResult> checkAutoLogout({
    required String userId,
    String? sessionId,
    String? loginFcmToken,
  }) async {
    try {
      if (!sessionCheckEnabled) {
        debugPrint('AUTO LOGOUT CHECK DISABLED');

        return AutoLogoutResult.unavailable;
      }

      if (userId.trim().isEmpty || userId == '0') {
        return AutoLogoutResult.valid;
      }

      final registeredToken = loginFcmToken?.trim();
      final fcmToken = registeredToken != null && registeredToken.isNotEmpty
          ? registeredToken
          : await getFcmToken();

      if (fcmToken == null || fcmToken.isEmpty) {
        debugPrint('AUTO LOGOUT: FCM TOKEN NOT FOUND');

        return AutoLogoutResult.unavailable;
      }

      // ==========================================
      // POST PARAMETERS
      // ==========================================

      final params = <String, dynamic>{'userId': userId, 'fcmRegId': fcmToken};

      if (sessionId != null && sessionId.isNotEmpty) {
        params['sessionId'] = sessionId;
      }

      debugPrint('========== AUTO LOGOUT ==========');
      debugPrint('API: ${ApiClient.fcmDelete}');
      debugPrint('USER ID: $userId');
      debugPrint('PARAMETERS: ${params.keys.toList()}');

      // ==========================================
      // CALL API
      // ==========================================

      final response = await dioClient.client.post(
        ApiClient.fcmDelete,
        data: FormData.fromMap(params),
      );

      dynamic data = response.data;

      if (data is String) {
        data = jsonDecode(data.trim());
      }

      if (data is! Map) {
        debugPrint('INVALID AUTO LOGOUT RESPONSE');

        return AutoLogoutResult.unavailable;
      }

      debugPrint('HTTP STATUS: ${response.statusCode}');
      debugPrint('API STATUS: ${data['status']}');
      debugPrint('LOGOUT REQUIRED: ${data['shouldLogout']}');
      debugPrint('=================================');

      // ==========================================
      // NEW: EXPLICIT SESSION REVOCATION RESPONSE
      // ==========================================

      if (data['shouldLogout'] == true) {
        return AutoLogoutResult.revoked;
      }

      if (data['shouldLogout'] == false) {
        return AutoLogoutResult.valid;
      }

      // ==========================================
      // SUPPORT EXISTING JAVA API RESPONSE
      // ==========================================

      if (legacyStatusMeansRevoked) {
        final status = data['status'];
        final legacyStatus = status is String
            ? status.trim().toLowerCase()
            : null;
        if (status == true || legacyStatus == 'yes') {
          return AutoLogoutResult.revoked;
        }

        if (status == false || legacyStatus == 'no') {
          return AutoLogoutResult.valid;
        }
      }

      // Unknown response must not logout the user.

      return AutoLogoutResult.unavailable;
    } on DioException catch (e) {
      debugPrint('AUTO LOGOUT API ERROR: ${e.message}');

      return AutoLogoutResult.unavailable;
    } catch (e) {
      debugPrint('AUTO LOGOUT ERROR: ${e.runtimeType}');

      return AutoLogoutResult.unavailable;
    }
  }
}
