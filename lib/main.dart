// // import 'package:firebase_core/firebase_core.dart';
// // import 'package:firebase_messaging/firebase_messaging.dart';
// // import 'package:flutter/material.dart';
// // import 'package:image_picker_android/image_picker_android.dart';
// // import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

// // import 'package:solufine/app.dart';
// // import 'package:solufine/core/di/global_di.dart';
// // import 'package:solufine/core/location_tracking/background_location_service.dart';
// // import 'package:solufine/core/notifications/fcm_service.dart';
// // import 'package:solufine/core/notifications/local_notification_service.dart';

// // @pragma('vm:entry-point')
// // Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
// //   await Firebase.initializeApp();
// //   debugPrint(
// //     '[LocalNotificationService] Background message received: ${message.messageId}',
// //   );
// //   // Firebase displays notification payloads in the background itself.
// //   // Data-only messages need a local notification.
// //   if (message.notification == null) {
// //     final title = message.data['notificationTitle']?.toString() ?? 'Solufine';
// //     final body =
// //         message.data['notificationMessage']?.toString() ??
// //         message.data['body']?.toString() ??
// //         '';
// //     try {
// //       await LocalNotificationService.instance.initialize();
// //       await LocalNotificationService.instance.showNotification(
// //         title: title,
// //         body: body,
// //         data: message.data,
// //       );
// //     } catch (error, stackTrace) {
// //       debugPrint(
// //         '[LocalNotificationService] Background notification display failed: $error',
// //       );
// //       debugPrintStack(stackTrace: stackTrace);
// //     }
// //   }
// //   await LocalNotificationService.instance.handleLocationNotification(
// //     data: message.data,
// //     title: message.notification?.title,
// //     body: message.notification?.body,
// //   );
// // }

// // Future<void> main() async {
// //   WidgetsFlutterBinding.ensureInitialized();

// //   final imagePicker = ImagePickerPlatform.instance;
// //   if (imagePicker is ImagePickerAndroid) {
// //     imagePicker.useAndroidPhotoPicker = true;
// //   }

// //   await Firebase.initializeApp();

// //   FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

// //   await initGlobalDi();

// //   await LocalNotificationService.instance.initialize();

// //   await FcmService.instance.initialize();

// //   await BackgroundLocationService.initialize();

// //   await BackgroundLocationService.checkServiceStatus();

// //   runApp(const MyApp());
// // }



// import 'package:firebase_core/firebase_core.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/foundation.dart';

// import 'package:image_picker_android/image_picker_android.dart';
// import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

// import 'package:solufine/app.dart';
// import 'package:solufine/core/di/global_di.dart';
// import 'package:solufine/core/location_tracking/background_location_service.dart';
// import 'package:solufine/core/notifications/fcm_service.dart';
// import 'package:solufine/core/notifications/local_notification_service.dart';

// // NEW: Firebase Web Configuration
// import 'firebase_web_options.dart';

// // ============================================================
// // FIREBASE BACKGROUND MESSAGE HANDLER
// // ============================================================

// @pragma('vm:entry-point')
// Future<void> firebaseMessagingBackgroundHandler(
//   RemoteMessage message,
// ) async {

//   await Firebase.initializeApp();

//   debugPrint(
//     '[LocalNotificationService] Background message received: ${message.messageId}',
//   );

//   // Firebase displays notification payloads in the background itself.
//   // Data-only messages need a local notification.

//   if (message.notification == null) {

//     final title =
//         message.data['notificationTitle']?.toString() ??
//         'Solufine';

//     final body =
//         message.data['notificationMessage']?.toString() ??
//         message.data['body']?.toString() ??
//         '';

//     try {

//       await LocalNotificationService.instance.initialize();

//       await LocalNotificationService.instance.showNotification(
//         title: title,
//         body: body,
//         data: message.data,
//       );

//     } catch (error, stackTrace) {

//       debugPrint(
//         '[LocalNotificationService] Background notification display failed: $error',
//       );

//       debugPrintStack(stackTrace: stackTrace);
//     }
//   }

//   await LocalNotificationService.instance.handleLocationNotification(
//     data: message.data,
//     title: message.notification?.title,
//     body: message.notification?.body,
//   );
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

//     final imagePicker = ImagePickerPlatform.instance;

//     if (imagePicker is ImagePickerAndroid) {
//       imagePicker.useAndroidPhotoPicker = true;
//     }
//   }

//   // ==========================================================
//   // FIREBASE INITIALIZATION - ANDROID AND WEB
//   // ==========================================================

//   if (kIsWeb) {

//     await Firebase.initializeApp(
//       options: DefaultFirebaseOptions.web,
//     );

//     debugPrint('Firebase Web initialized successfully');

//   } else {

//     await Firebase.initializeApp();

//     debugPrint('Firebase Mobile initialized successfully');
//   }

//   // ==========================================================
//   // FIREBASE BACKGROUND MESSAGE - MOBILE ONLY
//   // ==========================================================

//   if (!kIsWeb) {

//     FirebaseMessaging.onBackgroundMessage(
//       firebaseMessagingBackgroundHandler,
//     );
//   }

//   // ==========================================================
//   // GLOBAL DEPENDENCY INJECTION - ALL PLATFORMS
//   // ==========================================================

//   await initGlobalDi();

//   // ==========================================================
//   // MOBILE SPECIFIC SERVICES
//   // ==========================================================

//   if (!kIsWeb) {

//     await LocalNotificationService.instance.initialize();

//     await FcmService.instance.initialize();

//     await BackgroundLocationService.initialize();

//     await BackgroundLocationService.checkServiceStatus();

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

import 'package:solufine/core/caller_id/caller_id_overlay.dart';
import 'package:solufine/core/caller_id/caller_id_overlay_window.dart';
import 'package:solufine/core/caller_id/caller_id_service.dart';

import 'package:solufine/core/di/global_di.dart';

import 'package:solufine/core/location_tracking/background_location_service.dart';

import 'package:solufine/core/notifications/fcm_service.dart';
import 'package:solufine/core/notifications/local_notification_service.dart';

import 'firebase_web_options.dart';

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

        scaffoldBackgroundColor:
            Colors.transparent,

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

    // IMPORTANT: START PHONE STATE LISTENER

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

    await LocalNotificationService.instance.initialize();

    await FcmService.instance.initialize();

    await BackgroundLocationService.initialize();

    await BackgroundLocationService.checkServiceStatus();

    // ========================================================
    // IMPORTANT: INITIALIZE CALLER ID SERVICE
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
