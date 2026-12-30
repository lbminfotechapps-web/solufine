
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart' as wm;

// ============================================================
// CONSTANTS
// ============================================================

const String plantCareTask =
    'solufine-plant-care-reminder';

const String _prefsKey =
    'solufine-plant-care-reminders-v1';

const InitializationSettings _initializationSettings =
    InitializationSettings(
  android: AndroidInitializationSettings(
    '@mipmap/ic_launcher',
  ),
);

const NotificationDetails _notificationDetails =
    NotificationDetails(
  android: AndroidNotificationDetails(
    'solufine_plant_care',
    'Plant Care Reminders',
    channelDescription:
        'Solufine plant care notifications',
    importance: Importance.high,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    autoCancel: true,
  ),
);

// ============================================================
// CARE REMINDER MODEL
// ============================================================

class CareReminder {
  final int id;
  final String title;
  final int days;

  const CareReminder(
    this.id,
    this.title,
    this.days,
  );

  String get workName => 'solufine-plant-care-$id';

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'days': days,
    };
  }

  factory CareReminder.fromJson(
    Map<String, dynamic> json,
  ) {
    return CareReminder(
      json['id'] as int,
      json['title'] as String,
      json['days'] as int,
    );
  }
}

// ============================================================
// BACKGROUND WORKMANAGER CALLBACK
// ============================================================

@pragma('vm:entry-point')
void plantCareCallbackDispatcher() {
  wm.Workmanager().executeTask(
    (task, inputData) async {
      WidgetsFlutterBinding.ensureInitialized();
      DartPluginRegistrant.ensureInitialized();

      debugPrint('================================');
      debugPrint('BACKGROUND TASK: $task');
      debugPrint('INPUT DATA: $inputData');
      debugPrint('================================');

      if (task == plantCareTask) {
        return await executePlantCareTask(inputData);
      }

      return true;
    },
  );
}

// ============================================================
// EXECUTE BACKGROUND PLANT CARE TASK
// ============================================================

Future<bool> executePlantCareTask(
  Map<String, dynamic>? inputData,
) async {
  try {
    final id = int.tryParse(
      inputData?['id']?.toString() ?? '',
    );

    if (id == null) {
      debugPrint('Plant reminder ID is missing');
      return true;
    }

    final reminders = await ReminderService().all();

    final matching = reminders
        .where((reminder) => reminder.id == id)
        .toList();

    // Reminder may have been deleted.
    if (matching.isEmpty) {
      debugPrint('Plant reminder not found: $id');
      return true;
    }

    final reminder = matching.first;

    final plugin = FlutterLocalNotificationsPlugin();

    // Initialize notification plugin.
    await plugin.initialize(
      settings: _initializationSettings,
    );

    // Display notification.
    await plugin.show(
      id: reminder.id,
      title: reminder.title,
      body: 'Time to check your plant.',
      notificationDetails: _notificationDetails,
      payload: 'plant_care_${reminder.id}',
    );

    debugPrint(
      'Plant reminder notification displayed: '
      '${reminder.id}',
    );

    return true;
  } catch (e, stackTrace) {
    debugPrint('Plant reminder background error: $e');

    debugPrintStack(
      stackTrace: stackTrace,
    );

    return false;
  }
}

// ============================================================
// REMINDER SERVICE
// ============================================================

class ReminderService {
  final SharedPreferencesAsync _prefs =
      SharedPreferencesAsync();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  // ==========================================================
  // INITIALIZE NOTIFICATIONS
  // ==========================================================

  Future<void> initialize() async {
    await _notifications.initialize(
      settings: _initializationSettings,
    );

    final android = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        'solufine_plant_care',
        'Plant Care Reminders',
        description:
            'Solufine plant care notifications',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );

    debugPrint('Plant reminder service initialized');
  }

  // ==========================================================
  // CHECK NOTIFICATION PERMISSION
  // ==========================================================

  Future<void> _checkNotificationPermission() async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (android == null) {
      throw UnsupportedError(
        'Plant reminders currently support Android only.',
      );
    }

    final granted =
        await android.requestNotificationsPermission();

    final enabled =
        await android.areNotificationsEnabled();

    if (granted == false || enabled == false) {
      throw StateError(
        'Allow plant care notifications in Android settings.',
      );
    }
  }

  // ==========================================================
  // GET ALL REMINDERS
  // ==========================================================

  Future<List<CareReminder>> all() async {
    final raw = await _prefs.getString(_prefsKey);

    if (raw == null || raw.isEmpty) {
      return [];
    }

    final data = jsonDecode(raw);

    if (data is! List) {
      throw const FormatException(
        'Invalid saved plant reminder data.',
      );
    }

    final reminders = data
        .map(
          (item) => CareReminder.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();

    reminders.sort(
      (a, b) => a.title.compareTo(b.title),
    );

    return reminders;
  }

  // ==========================================================
  // SAVE REMINDERS
  // ==========================================================

  Future<void> _save(
    List<CareReminder> values,
  ) async {
    final encoded = jsonEncode(
      values.map((reminder) {
        return reminder.toJson();
      }).toList(),
    );

    await _prefs.setString(
      _prefsKey,
      encoded,
    );

    debugPrint(
      'Saved plant reminders: ${values.length}',
    );
  }

  // ==========================================================
  // ADD OR UPDATE REMINDER
  // ==========================================================

  Future<void> add(
    String title,
    int days,
  ) async {
    title = title.trim();

    // Validate reminder.
    if (title.isEmpty) {
      throw ArgumentError(
        'Reminder title is required.',
      );
    }

    if (days < 1 || days > 365) {
      throw ArgumentError(
        'Choose a reminder from 1 to 365 days.',
      );
    }

    await _checkNotificationPermission();

    // Read existing reminders.
    final before = await all();

    final existing = before
        .where(
          (reminder) => reminder.title == title,
        )
        .toList();

    // Reuse existing ID or generate a new ID.
    int id = existing.isNotEmpty
        ? existing.first.id
        : DateTime.now()
            .millisecondsSinceEpoch
            .remainder(2147483647);

    // Prevent duplicate IDs.
    while (existing.isEmpty &&
        before.any(
          (reminder) => reminder.id == id,
        )) {
      id = (id + 1) % 2147483647;
    }

    final reminder = CareReminder(
      id,
      title,
      days,
    );

    // Update reminder list.
    final updated = before
        .where(
          (item) => item.id != id,
        )
        .toList()
      ..add(reminder);

    await _save(updated);

    try {
      // Register periodic background task.
      await wm.Workmanager().registerPeriodicTask(
        reminder.workName,
        plantCareTask,

        frequency: Duration(
          days: days,
        ),

        initialDelay: Duration(
          days: days,
        ),

        existingWorkPolicy:
            wm.ExistingPeriodicWorkPolicy.replace,

        inputData: {
          'id': reminder.id,
        },
      );

      debugPrint('================================');
      debugPrint('PLANT REMINDER REGISTERED');
      debugPrint('ID: ${reminder.id}');
      debugPrint('TITLE: ${reminder.title}');
      debugPrint('DAYS: ${reminder.days}');
      debugPrint('WORK NAME: ${reminder.workName}');
      debugPrint('================================');
    } catch (e) {
      // Restore previous data if scheduling fails.
      await _save(before);

      debugPrint(
        'Plant reminder registration failed: $e',
      );

      rethrow;
    }
  }

  // ==========================================================
  // REMOVE REMINDER
  // ==========================================================

  Future<void> remove(
    CareReminder reminder,
  ) async {
    final before = await all();

    final updated = before
        .where(
          (item) => item.id != reminder.id,
        )
        .toList();

    // Remove persisted reminder first.
    await _save(updated);

    try {
      // Cancel background task.
      await wm.Workmanager().cancelByUniqueName(
        reminder.workName,
      );
    } catch (e) {
      await _save(before);
      rethrow;
    }

    // Cancel existing displayed notification.
    await _notifications.cancel(
      id: reminder.id,
    );

    debugPrint(
      'Plant reminder removed: ${reminder.id}',
    );
  }

  // ==========================================================
  // TEST IMMEDIATE NOTIFICATION
  // ==========================================================

  Future<void> testNotification() async {
    await initialize();

    await _checkNotificationPermission();

    await _notifications.show(
      id: 987654,
      title: 'Plant Care Reminder',
      body: 'Your plant care notification is working.',
      notificationDetails: _notificationDetails,
      payload: 'plant_care_test',
    );

    debugPrint(
      'Test plant notification displayed',
    );
  }

  // ==========================================================
  // REMOVE ALL PLANT REMINDERS
  // ==========================================================

  Future<void> removeAll() async {
    final reminders = await all();

    for (final reminder in reminders) {
      await remove(reminder);
    }

    debugPrint('All plant reminders removed');
  }
}
