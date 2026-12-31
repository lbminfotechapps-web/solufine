
// import 'package:firebase_core/firebase_core.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/foundation.dart';
// import 'package:get_it/get_it.dart';

// import 'package:image_picker_android/image_picker_android.dart';
// import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

// import 'package:solufine/app.dart';

// import 'package:solufine/core/caller_id/caller_id_overlay.dart';
// import 'package:solufine/core/caller_id/caller_id_overlay_window.dart';
// import 'package:solufine/core/caller_id/caller_id_service.dart';

// import 'package:solufine/core/di/global_di.dart';

// import 'package:solufine/core/location_tracking/background_location_service.dart';

// import 'package:solufine/core/notifications/fcm_service.dart';
// import 'package:solufine/core/notifications/local_notification_service.dart';
// import 'package:solufine/core/services/nearby_dealer/nearby_dealer_background_service.dart';

// import 'firebase_web_options.dart';

// // ============================================================
// // CALLER ID OVERLAY ENTRY POINT
// // ============================================================



// @pragma('vm:entry-point')
// void overlayMain() {
//   WidgetsFlutterBinding.ensureInitialized();

//   debugPrint('[OVERLAY ENGINE] overlayMain started');

//   runApp(
//     MaterialApp(
//       debugShowCheckedModeBanner: false,

//       color: Colors.transparent,

//       theme: ThemeData(
//         useMaterial3: true,

//         scaffoldBackgroundColor:
//             Colors.transparent,

//         canvasColor: Colors.transparent,

//         colorScheme: ColorScheme.fromSeed(
//           seedColor: const Color(0xFF087E53),
//         ),
//       ),

//       home: const CallerIdOverlayWindow(),
//     ),
//   );
// }




// // ============================================================
// // FIREBASE BACKGROUND MESSAGE HANDLER
// // ============================================================

// @pragma('vm:entry-point')
// Future<void> firebaseMessagingBackgroundHandler(
//   RemoteMessage message,
// ) async {

//   await Firebase.initializeApp();

//   debugPrint(
//     '[LocalNotificationService] '
//     'Background message received: ${message.messageId}',
//   );

//   if (message.notification == null) {

//     final title =
//         message.data['notificationTitle']?.toString() ??
//             'Solufine';

//     final body =
//         message.data['notificationMessage']?.toString() ??
//             message.data['body']?.toString() ??
//             '';

//     try {

//       await LocalNotificationService.instance.initialize();

//       await LocalNotificationService.instance.showNotification(
//         title: title,
//         body: body,
//         data: message.data,
//       );

//     } catch (error, stackTrace) {

//       debugPrint(
//         '[LocalNotificationService] '
//         'Background notification failed: $error',
//       );

//       debugPrintStack(
//         stackTrace: stackTrace,
//       );
//     }
//   }

//   await LocalNotificationService.instance
//       .handleLocationNotification(
//     data: message.data,
//     title: message.notification?.title,
//     body: message.notification?.body,
//   );
// }

// // ============================================================
// // INITIALIZE CALLER ID SERVICE
// // ============================================================

// Future<void> initializeCallerIdService() async {

//   if (!CallerIdService.isAndroid) {

//     debugPrint(
//       '[CALLER ID] Unsupported platform',
//     );

//     return;
//   }

//   try {

//     debugPrint(
//       '========== CALLER ID INITIALIZATION ==========',
//     );

//     final bool isRegistered =
//         GetIt.I.isRegistered<CallerIdService>();

//     debugPrint(
//       '[CALLER ID] DI registered: $isRegistered',
//     );

//     if (!isRegistered) {

//       debugPrint(
//         '[CALLER ID] Service not registered in GetIt',
//       );

//       return;
//     }

//     final callerIdService =
//         GetIt.I<CallerIdService>();

//     // IMPORTANT: START PHONE STATE LISTENER

//     await callerIdService.initialize();

//     debugPrint(
//       '[CALLER ID] Enabled: ${callerIdService.enabled}',
//     );

//     debugPrint(
//       '[CALLER ID] Screening role granted: '
//       '${callerIdService.isScreeningRoleGranted}',
//     );

//     debugPrint(
//       '=============================================',
//     );

//   } catch (error, stackTrace) {

//     debugPrint(
//       '[CALLER ID] Initialization error: $error',
//     );

//     debugPrintStack(
//       stackTrace: stackTrace,
//     );
//   }
// }

// // ============================================================
// // MAIN APPLICATION
// // ============================================================

// Future<void> main() async {

//   WidgetsFlutterBinding.ensureInitialized();

//   // ==========================================================
//   // ANDROID PHOTO PICKER
//   // ==========================================================

//   if (!kIsWeb) {

//     final imagePicker =
//         ImagePickerPlatform.instance;

//     if (imagePicker is ImagePickerAndroid) {

//       imagePicker.useAndroidPhotoPicker = true;
//     }
//   }

//   // ==========================================================
//   // FIREBASE INITIALIZATION
//   // ==========================================================

//   if (kIsWeb) {

//     await Firebase.initializeApp(
//       options: DefaultFirebaseOptions.web,
//     );

//     debugPrint(
//       'Firebase Web initialized successfully',
//     );

//   } else {

//     await Firebase.initializeApp();

//     debugPrint(
//       'Firebase Mobile initialized successfully',
//     );
//   }

//   // ==========================================================
//   // FIREBASE BACKGROUND MESSAGE
//   // ==========================================================

//   if (!kIsWeb) {

//     FirebaseMessaging.onBackgroundMessage(
//       firebaseMessagingBackgroundHandler,
//     );
//   }

//   // ==========================================================
//   // GLOBAL DEPENDENCY INJECTION
//   // ==========================================================

//   await initGlobalDi();

//   // ==========================================================
//   // MOBILE SPECIFIC SERVICES
//   // ==========================================================

//   if (!kIsWeb) {

//     await LocalNotificationService.instance.initialize();
//     await FcmService.instance.initialize();

//   //  await BackgroundLocationService.initialize();

//     await NearbyDealerBackgroundService.initialize();
//     await BackgroundLocationService.checkServiceStatus();

//     // ========================================================
//     // IMPORTANT: INITIALIZE CALLER ID SERVICE
//     // ========================================================

//     await initializeCallerIdService();

//   } else {

//     debugPrint(
//       'Web platform: Mobile background services skipped',
//     );
//   }

//   // ==========================================================
//   // START APPLICATION
//   // ==========================================================

//   runApp(const MyApp());
// }


import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import 'package:solufine/app.dart';

import 'package:solufine/core/caller_id/caller_id_overlay_window.dart';
import 'package:solufine/core/caller_id/caller_id_service.dart';

import 'package:solufine/core/di/global_di.dart';

import 'package:solufine/core/notifications/fcm_service.dart';
import 'package:solufine/core/notifications/local_notification_service.dart';

// ============================================================
// NEW: NEARBY DEALER BACKGROUND SERVICE
// ============================================================

import 'package:solufine/core/services/nearby_dealer/nearby_dealer_background_service.dart';

import 'package:flutter/services.dart' show MethodChannel;
import 'package:solufine/core/services/nearby_dealer/nearby_dealer_dialog.dart';
import 'package:solufine/core/theme/app_theme.dart';
import 'package:solufine/core/theme/app_theme_colors.dart';
import 'firebase_web_options.dart';

@pragma('vm:entry-point')
void dealerDialogMain(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  final navigator = GlobalKey<NavigatorState>();
  runApp(MaterialApp(
    navigatorKey: navigator,
    theme: AppColor.getLightTheme(
      AppThemeColors.fromId(args.length > 1 ? args[1] : null),
    ),
    debugShowCheckedModeBanner: false,
    color: Colors.transparent,
    home: const SizedBox.expand(),
  ));

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    var openList = false;
    try {
      openList = await NearbyDealerDialog.show(
        context: navigator.currentState!.overlay!.context,
        dealerCount: int.tryParse(args.first) ?? 0,
        onAskLater: () async {
          final saved = await const MethodChannel('solufine/dealer_dialog')
              .invokeMethod<bool>('askLater');
          if (saved != true) throw StateError('Location was not saved');
        },
      );
    } finally {
      await const MethodChannel('solufine/dealer_dialog')
          .invokeMethod<void>('finish', openList);
    }
  });
}

// ============================================================
// CALLER ID OVERLAY ENTRY POINT
// ============================================================

@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint('[OVERLAY ENGINE] overlayMain started');

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,

      color: Colors.transparent,

      theme: ThemeData(
        useMaterial3: true,

        scaffoldBackgroundColor: Colors.transparent,

        canvasColor: Colors.transparent,

        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087E53),
        ),
      ),

      home: const CallerIdOverlayWindow(),
    ),
  );
}

// ============================================================
// FIREBASE BACKGROUND MESSAGE HANDLER
// ============================================================

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {

  await Firebase.initializeApp();

  debugPrint(
    '[LocalNotificationService] '
    'Background message received: ${message.messageId}',
  );

  if (message.notification == null) {

    final title =
        message.data['notificationTitle']?.toString() ??
            'Solufine';

    final body =
        message.data['notificationMessage']?.toString() ??
            message.data['body']?.toString() ??
            '';

    try {

      await LocalNotificationService.instance.initialize();

      await LocalNotificationService.instance.showNotification(
        title: title,
        body: body,
        data: message.data,
      );

    } catch (error, stackTrace) {

      debugPrint(
        '[LocalNotificationService] '
        'Background notification failed: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );
    }
  }

  // EXISTING LOCATION NOTIFICATION HANDLING

  await LocalNotificationService.instance
      .handleLocationNotification(
    data: message.data,
    title: message.notification?.title,
    body: message.notification?.body,
  );
}

// ============================================================
// INITIALIZE CALLER ID SERVICE
// ============================================================

Future<void> initializeCallerIdService() async {

  if (!CallerIdService.isAndroid) {

    debugPrint(
      '[CALLER ID] Unsupported platform',
    );

    return;
  }

  try {

    debugPrint(
      '========== CALLER ID INITIALIZATION ==========',
    );

    final bool isRegistered =
        GetIt.I.isRegistered<CallerIdService>();

    debugPrint(
      '[CALLER ID] DI registered: $isRegistered',
    );

    if (!isRegistered) {

      debugPrint(
        '[CALLER ID] Service not registered in GetIt',
      );

      return;
    }

    final callerIdService =
        GetIt.I<CallerIdService>();

    // START PHONE STATE LISTENER

    await callerIdService.initialize();

    debugPrint(
      '[CALLER ID] Enabled: ${callerIdService.enabled}',
    );

    debugPrint(
      '[CALLER ID] Screening role granted: '
      '${callerIdService.isScreeningRoleGranted}',
    );

    debugPrint(
      '=============================================',
    );

  } catch (error, stackTrace) {

    debugPrint(
      '[CALLER ID] Initialization error: $error',
    );

    debugPrintStack(
      stackTrace: stackTrace,
    );
  }
}

// ============================================================
// MAIN APPLICATION
// ============================================================

Future<void> main() async {

  WidgetsFlutterBinding.ensureInitialized();

  // ==========================================================
  // ANDROID PHOTO PICKER
  // ==========================================================

  if (!kIsWeb) {

    final imagePicker =
        ImagePickerPlatform.instance;

    if (imagePicker is ImagePickerAndroid) {

      imagePicker.useAndroidPhotoPicker = true;
    }
  }

  // ==========================================================
  // FIREBASE INITIALIZATION
  // ==========================================================

  if (kIsWeb) {

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.web,
    );

    debugPrint(
      'Firebase Web initialized successfully',
    );

  } else {

    await Firebase.initializeApp();

    debugPrint(
      'Firebase Mobile initialized successfully',
    );
  }

  // ==========================================================
  // FIREBASE BACKGROUND MESSAGE
  // ==========================================================

  if (!kIsWeb) {

    FirebaseMessaging.onBackgroundMessage(
      firebaseMessagingBackgroundHandler,
    );
  }

  // ==========================================================
  // GLOBAL DEPENDENCY INJECTION
  // ==========================================================

  await initGlobalDi();

  // ==========================================================
  // MOBILE SPECIFIC SERVICES
  // ==========================================================

  if (!kIsWeb) {

    // ========================================================
    // EXISTING LOCAL NOTIFICATION SERVICE
    // ========================================================

    await LocalNotificationService.instance.initialize();

    // ========================================================
    // EXISTING FIREBASE CLOUD MESSAGING
    // ========================================================

    await FcmService.instance.initialize();

    // ========================================================
    // NEW: NEARBY DEALER BACKGROUND SERVICE
    // ========================================================

    if (defaultTargetPlatform ==
        TargetPlatform.android) {

      try {

        await NearbyDealerBackgroundService.initialize();

        debugPrint(
          '[NEARBY DEALER] Service initialized successfully',
        );

      } catch (error, stackTrace) {

        debugPrint(
          '[NEARBY DEALER] Initialization error: $error',
        );

        debugPrintStack(
          stackTrace: stackTrace,
        );
      }
    }

    // ========================================================
    // EXISTING CALLER ID SERVICE
    // ========================================================

    await initializeCallerIdService();

  } else {

    debugPrint(
      'Web platform: Mobile background services skipped',
    );
  }

  // ==========================================================
  // START APPLICATION
  // ==========================================================

  runApp(const MyApp());
}