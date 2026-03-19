import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../constants/app_constants.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  bool _initialized = false;

  GlobalKey<NavigatorState>? _navigatorKey;

  // ✅ v3 suffix forces Android to recreate channels fresh with correct sound.
  // v2 channels were created silently (no sound) and Android locks them forever.
  // Bumping to v3 abandons old silent channels and creates new ones with alarm.mp3.
  static const String _mealChannelId   = 'meal_reminders_v3';
  static const String _medChannelId    = 'medication_alarms_v3';
  static const String _moodChannelId   = 'mood_checkins_v3';
  static const String _weeklyChannelId = 'weekly_summary_v3';
  static const String _missedChannelId = 'missed_alerts_v3';

  static const int _mealBaseId   = 1000;
  static const int _medBaseId    = 2000;
  static const int _moodBaseId   = 3000;
  static const int _weeklyId     = 4000;
  static const int _missedBaseId = 5000;

  // ✅ CRITICAL: Must match _maxSlotsPerMedication in medication_time_picker.dart
  // and _slotsPerMedication in medication_provider.dart — all three are 100.
  static const int _slotsPerMedication = 100;

  // ── Initialize ─────────────────────────────────────────────────────────────
  Future<void> initialize({
    GlobalKey<NavigatorState>? navigatorKey,
  }) async {
    if (_initialized) return;
    _navigatorKey = navigatorKey;

    tz.initializeTimeZones();
    _setLocalTimezone();

    const androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS:     iosSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse:           _onNotificationTapped,
      onDidReceiveBackgroundNotificationResponse: _onNotificationTapped,
    );

    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final canSchedule = await android.canScheduleExactNotifications();
        if (canSchedule == false) {
          await android.requestExactAlarmsPermission();
        }
        await android.requestNotificationsPermission();
      }
    }

    await _createChannels();
    await _setupFCM();
    _initialized = true;
    debugPrint('[NotificationService] Initialized ✅');
  }

  // ── Set local timezone ─────────────────────────────────────────────────────
  void _setLocalTimezone() {
    try {
      final offsetMinutes = DateTime.now().timeZoneOffset.inMinutes;
      final allZones = tz.timeZoneDatabase.locations;
      tz.Location? match;

      for (final location in allZones.values) {
        final zones = location.zones;
        if (zones.isNotEmpty) {
          final offsetMs = zones.last.offset;
          if (offsetMs == offsetMinutes * 60 * 1000) {
            match = location;
            final name = location.name;
            if (name == 'Asia/Kolkata' ||
                name == 'America/New_York' ||
                name == 'America/Los_Angeles' ||
                name == 'Europe/London' ||
                name == 'Asia/Dubai' ||
                name == 'Asia/Singapore') {
              break;
            }
          }
        }
      }

      if (match != null) {
        tz.setLocalLocation(match);
        debugPrint('[TZ] Local timezone set to: ${match.name}');
      } else {
        tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
        debugPrint('[TZ] Fallback timezone: Asia/Kolkata');
      }
    } catch (e) {
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
        debugPrint('[TZ] Error fallback timezone: Asia/Kolkata ($e)');
      } catch (_) {}
    }
  }

  // ── Create Android Notification Channels ───────────────────────────────────
  // ✅ v3 channels are created fresh with RawResourceAndroidNotificationSound('alarm')
  // so MIUI/Redmi cannot silently downgrade the sound to none.
  Future<void> _createChannels() async {
    if (!Platform.isAndroid) return;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    await android.createNotificationChannel(const AndroidNotificationChannel(
      _mealChannelId, 'Meal Reminders',
      description:     'Gentle reminders for your child\'s meals',
      importance:      Importance.high,
      playSound:       true,
      enableVibration: true,
    ));

    // ✅ Medication channel — Importance.max + explicit alarm sound
    // RawResourceAndroidNotificationSound('alarm') points to res/raw/alarm.mp3
    // This is the key fix for MIUI — explicit sound URI cannot be silenced by MIUI.
    await android.createNotificationChannel(AndroidNotificationChannel(
      _medChannelId, 'Medication Alarms',
      description:      'Important medication alarms — don\'t miss them!',
      importance:       Importance.max,
      playSound:        true,
      sound:            const RawResourceAndroidNotificationSound('alarm'),
      enableVibration:  true,
      enableLights:     true,
      vibrationPattern: Int64List.fromList([0, 500, 200, 500, 200, 500]),
    ));

    await android.createNotificationChannel(const AndroidNotificationChannel(
      _moodChannelId, 'Mood Check-ins',
      description: 'Daily mood tracking reminders',
      importance:  Importance.defaultImportance,
      playSound:   true,
    ));

    await android.createNotificationChannel(const AndroidNotificationChannel(
      _weeklyChannelId, 'Weekly Summary',
      description: 'Your child\'s weekly progress report',
      importance:  Importance.high,
      playSound:   true,
    ));

    await android.createNotificationChannel(AndroidNotificationChannel(
      _missedChannelId, 'Missed Alerts',
      description:      'Alerts for missed meals and medications',
      importance:       Importance.max,
      playSound:        true,
      sound:            const RawResourceAndroidNotificationSound('alarm'),
      enableVibration:  true,
      vibrationPattern: Int64List.fromList([0, 500, 200, 500]),
    ));
  }

  // ── FCM Setup ──────────────────────────────────────────────────────────────
  Future<void> _setupFCM() async {
    final settings = await _fcm.requestPermission(
      alert:         true,
      badge:         true,
      sound:         true,
      criticalAlert: true,
      provisional:   false,
    );
    debugPrint('[FCM] Permission: ${settings.authorizationStatus}');

    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('[FCM] Foreground: ${message.notification?.title}');
      showFCMNotification(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleNotificationNavigation(message.data);
    });

    try {
      final token = await _fcm.getToken();
      if (token != null) {
        await _saveFCMToken(token);
        debugPrint('[FCM] Token saved ✅');
      }
    } catch (e) {
      debugPrint('[FCM] getToken() failed (non-fatal): $e');
    }

    _fcm.onTokenRefresh.listen((newToken) async {
      try {
        await _saveFCMToken(newToken);
        debugPrint('[FCM] Token refreshed ✅');
      } catch (e) {
        debugPrint('[FCM] Token refresh save failed: $e');
      }
    });
  }

  Future<void> _saveFCMToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fcm_token', token);
  }

  Future<String?> getFCMToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('fcm_token');
  }

  // ── Show FCM Notification ───────────────────────────────────────────────────
  Future<void> showFCMNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    final type    = message.data['type'] ?? 'general';
    final channel = _getChannelForType(type);

    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      notification.title ?? 'AutiCare 🌟',
      notification.body  ?? '',
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel, _getChannelName(type),
          importance:      Importance.max,
          priority:        Priority.high,
          playSound:       true,
          enableVibration: true,
          styleInformation: BigTextStyleInformation(
            notification.body               ?? '',
            htmlFormatBigText:              true,
            contentTitle:                   notification.title,
            htmlFormatContentTitle:         true,
          ),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // ── Schedule Meal Reminder ──────────────────────────────────────────────────
  Future<void> scheduleMealReminder({
    required int    id,
    required String mealName,
    required String mealEmoji,
    required String time,
    required String childName,
  }) async {
    final scheduledTime = _nextScheduledTime(time);
    if (scheduledTime == null) return;

    final reminderTime = scheduledTime.subtract(const Duration(minutes: 15));
    if (reminderTime.isAfter(tz.TZDateTime.now(tz.local))) {
      await _plugin.zonedSchedule(
        _mealBaseId + id,
        '$mealEmoji Mealtime in 15 mins!',
        'Today\'s $mealName is ready for $childName 🍽️',
        reminderTime,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _mealChannelId, 'Meal Reminders',
            importance:      Importance.high,
            priority:        Priority.high,
            playSound:       true,
            enableVibration: true,
            color:           const Color(0xFF4CAF50),
            styleInformation: BigTextStyleInformation(
              'Time to prepare $mealName for $childName! '
                  'A nutritious meal helps with focus 💚',
            ),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert:      true,
            presentSound:      true,
            interruptionLevel: InterruptionLevel.active,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }

    await _plugin.zonedSchedule(
      _mealBaseId + id + 500,
      '$mealEmoji Mealtime Now! 🍽️',
      '$mealName is ready for $childName',
      scheduledTime,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _mealChannelId, 'Meal Reminders',
          importance:      Importance.max,
          priority:        Priority.high,
          playSound:       true,
          enableVibration: true,
          color:           const Color(0xFF4CAF50),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    debugPrint('[Notifications] Meal reminder scheduled: $mealName at $time');
  }

  // ── Schedule Medication Alarm ───────────────────────────────────────────────
  // id = medicationIndex * 100 + j
  // 3 notifications per slot:
  //   _medBaseId + id        → 10-min early reminder
  //   _medBaseId + id + 500  → exact alarm at medication time
  //   _medBaseId + id + 900  → missed alert 30 min after
  Future<void> scheduleMedicationAlarm({
    required int    id,
    required String medName,
    required String dosage,
    required String emoji,
    required String time,
    required String childName,
  }) async {
    final scheduledTime = _nextScheduledTime(time);
    if (scheduledTime == null) {
      debugPrint('[Notifications] ❌ Could not parse time: $time');
      return;
    }

    debugPrint('[Notifications] Scheduling $medName at $time → $scheduledTime '
        '(now: ${tz.TZDateTime.now(tz.local)})');

    // 1. 10-min early reminder
    final reminderTime = scheduledTime.subtract(const Duration(minutes: 10));
    if (reminderTime.isAfter(tz.TZDateTime.now(tz.local))) {
      await _plugin.zonedSchedule(
        _medBaseId + id,
        '$emoji Medication in 10 mins',
        '$medName ($dosage) for $childName',
        reminderTime,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _medChannelId, 'Medication Alarms',
            importance:      Importance.high,
            priority:        Priority.high,
            playSound:       true,
            sound:           const RawResourceAndroidNotificationSound('alarm'),
            enableVibration: true,
            color:           const Color(0xFFFF7043),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }

    // 2. Exact alarm at medication time
    await _plugin.zonedSchedule(
      _medBaseId + id + 500,
      '🚨 $emoji Give $medName NOW!',
      '$dosage for $childName — Tap to mark as given ✅',
      scheduledTime,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _medChannelId, 'Medication Alarms',
          importance:       Importance.max,
          priority:         Priority.max,
          playSound:        true,
          sound:            const RawResourceAndroidNotificationSound('alarm'),
          enableVibration:  true,
          enableLights:     true,
          color:            const Color(0xFFFF7043),
          fullScreenIntent: true,
          ongoing:          true,
          autoCancel:       false,
          actions: const [
            AndroidNotificationAction('mark_taken', '✅ Mark as Given',
                showsUserInterface: true),
            AndroidNotificationAction('snooze_10', '⏰ Snooze 10 min'),
          ],
          styleInformation: BigTextStyleInformation(
            'It\'s time to give $medName ($dosage) to $childName.\n'
                'Don\'t miss this important medication! 💊',
          ),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert:       true,
          presentSound:       true,
          presentBadge:       true,
          interruptionLevel:  InterruptionLevel.critical,
          categoryIdentifier: 'MEDICATION',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    // 3. Missed alert — 30 min after scheduled time
    final missedTime = scheduledTime.add(const Duration(minutes: 30));
    await _plugin.zonedSchedule(
      _medBaseId + id + 900,
      '⚠️ MISSED: $medName Not Given!',
      '$childName hasn\'t received $medName yet. Please give it now!',
      missedTime,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _missedChannelId, 'Missed Alerts',
          importance:       Importance.max,
          priority:         Priority.max,
          playSound:        true,
          sound:            const RawResourceAndroidNotificationSound('alarm'),
          enableVibration:  true,
          color:            const Color(0xFFD32F2F),
          fullScreenIntent: true,
          styleInformation: BigTextStyleInformation(
            '$medName ($dosage) was scheduled for $time but hasn\'t been '
                'given to $childName. Please give it immediately! ⚠️',
          ),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert:      true,
          presentSound:      true,
          interruptionLevel: InterruptionLevel.critical,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    debugPrint('[Notifications] ✅ Scheduled: $medName at $time '
        '(IDs: ${_medBaseId + id}, ${_medBaseId + id + 500}, '
        '${_medBaseId + id + 900})');
  }

  // ── Cancel Medication Alarms ────────────────────────────────────────────────

  // Cancels all 3 slots for ONE composed id.
  Future<void> cancelMedicationAlarms(int composedId) async {
    await _plugin.cancel(_medBaseId + composedId);
    await _plugin.cancel(_medBaseId + composedId + 500);
    await _plugin.cancel(_medBaseId + composedId + 900);
    debugPrint('[Notifications] Cancelled slot composedId=$composedId '
        '(IDs: ${_medBaseId + composedId}, ${_medBaseId + composedId + 500}, '
        '${_medBaseId + composedId + 900})');
  }

  // Cancels ALL slots for an entire medication (all time slots).
  Future<void> cancelAllAlarmsForMedication(
      int medIndex, {
        int maxSlots = _slotsPerMedication,
      }) async {
    for (int j = 0; j < maxSlots; j++) {
      await cancelMedicationAlarms(medIndex * maxSlots + j);
    }
    debugPrint('[Notifications] ✅ Cancelled all $maxSlots slots '
        'for medication index $medIndex');
  }

  // ── Schedule Mood Check-ins ─────────────────────────────────────────────────
  Future<void> scheduleMoodCheckins({required String childName}) async {
    final times = [
      {'hour': 9,  'min': 0, 'msg': 'Good morning! 🌅 How is $childName feeling today?'},
      {'hour': 14, 'min': 0, 'msg': 'Afternoon check-in 🌤️ How is $childName doing?'},
      {'hour': 19, 'min': 0, 'msg': 'Evening mood log 🌙 How was $childName\'s day?'},
    ];

    for (int i = 0; i < times.length; i++) {
      final t   = times[i];
      final now = tz.TZDateTime.now(tz.local);
      var scheduledTime = tz.TZDateTime(
        tz.local, now.year, now.month, now.day,
        t['hour'] as int, t['min'] as int,
      );
      if (scheduledTime.isBefore(now)) {
        scheduledTime = scheduledTime.add(const Duration(days: 1));
      }

      await _plugin.zonedSchedule(
        _moodBaseId + i,
        '💭 Mood Check-in',
        t['msg'] as String,
        scheduledTime,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _moodChannelId, 'Mood Check-ins',
            importance: Importance.defaultImportance,
            priority:   Priority.defaultPriority,
            playSound:  true,
            color:      const Color(0xFF9C27B0),
            actions: const [
              AndroidNotificationAction('mood_great', '😊 Great'),
              AndroidNotificationAction('mood_okay',  '😐 Okay'),
              AndroidNotificationAction('mood_sad',   '😔 Sad'),
            ],
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
    debugPrint('[Notifications] Mood check-ins scheduled ✅');
  }

  // ── Schedule Weekly Summary (Sunday 8 PM) ──────────────────────────────────
  Future<void> scheduleWeeklySummary({required String childName}) async {
    final now = tz.TZDateTime.now(tz.local);
    var nextSunday =
    tz.TZDateTime(tz.local, now.year, now.month, now.day, 20, 0);
    while (nextSunday.weekday != DateTime.sunday) {
      nextSunday = nextSunday.add(const Duration(days: 1));
    }
    if (nextSunday.isBefore(now)) {
      nextSunday = nextSunday.add(const Duration(days: 7));
    }

    await _plugin.zonedSchedule(
      _weeklyId,
      '📊 Weekly Progress Report',
      'This week\'s summary for $childName is ready! See meals, meds & mood 🌟',
      nextSunday,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _weeklyChannelId, 'Weekly Summary',
          importance:      Importance.high,
          priority:        Priority.high,
          playSound:       true,
          color:           const Color(0xFF2196F3),
          styleInformation: const BigTextStyleInformation(
            'Check your child\'s weekly progress — meals completed, medications '
                'taken, and mood trends. Tap to view the full report! 📈',
          ),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
    debugPrint('[Notifications] Weekly summary scheduled for Sunday 8PM ✅');
  }

  // ── Show Missed Meal Rescheduled Notification ───────────────────────────────
  Future<void> showMissedMealRescheduled({
    required String mealName,
    required String mealEmoji,
    required String newDate,
    required String childName,
  }) async {
    await _plugin.show(
      _missedBaseId + DateTime.now().millisecond,
      '$mealEmoji Meal Rescheduled 📅',
      '$mealName for $childName has been moved to $newDate',
      NotificationDetails(
        android: AndroidNotificationDetails(
          _missedChannelId, 'Missed Alerts',
          importance:      Importance.high,
          priority:        Priority.high,
          playSound:       true,
          sound:           const RawResourceAndroidNotificationSound('alarm'),
          color:           const Color(0xFFFF9800),
          styleInformation: BigTextStyleInformation(
            '$mealName was missed today and has been automatically rescheduled '
                'to $newDate for $childName 🔄',
          ),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
    );
  }

  // ── Show Instant Notification ───────────────────────────────────────────────
  Future<void> showInstant({
    required String title,
    required String body,
    String type = 'general',
  }) async {
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _getChannelForType(type), _getChannelName(type),
          importance: Importance.high,
          priority:   Priority.high,
          playSound:  true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
    );
  }

  Future<void> cancelMealReminders(int mealIndex) async {
    await _plugin.cancel(_mealBaseId + mealIndex);
    await _plugin.cancel(_mealBaseId + mealIndex + 500);
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
    debugPrint('[Notifications] All cancelled');
  }

  // ── Schedule all for a child ────────────────────────────────────────────────
  Future<void> scheduleAllForChild({
    required String childName,
    required List<Map<String, dynamic>> medications,
    required List<Map<String, dynamic>> meals,
  }) async {
    await cancelAll();

    for (int i = 0; i < meals.length; i++) {
      final meal = meals[i];
      await scheduleMealReminder(
        id:        i,
        mealName:  meal['name']  as String,
        mealEmoji: meal['emoji'] as String? ?? '🍽️',
        time:      meal['time']  as String,
        childName: childName,
      );
    }

    for (int i = 0; i < medications.length; i++) {
      final med   = medications[i];
      final times = med['times'] as List<dynamic>;
      for (int j = 0; j < times.length; j++) {
        await scheduleMedicationAlarm(
          id:        i * _slotsPerMedication + j,
          medName:   med['name']   as String,
          dosage:    med['dosage'] as String,
          emoji:     med['emoji']  as String? ?? '💊',
          time:      times[j]      as String,
          childName: childName,
        );
      }
    }

    await scheduleMoodCheckins(childName: childName);
    await scheduleWeeklySummary(childName: childName);
    debugPrint('[Notifications] All scheduled for $childName ✅');
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────
  tz.TZDateTime? _nextScheduledTime(String time) {
    try {
      final parts   = time.split(':');
      final hour    = int.parse(parts[0]);
      final minute  = int.parse(parts[1]);
      final now     = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
          tz.local, now.year, now.month, now.day, hour, minute);
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      return scheduled;
    } catch (e) {
      debugPrint('[Notifications] _nextScheduledTime parse error: $e');
      return null;
    }
  }

  String _getChannelForType(String type) {
    switch (type) {
      case 'meal':       return _mealChannelId;
      case 'medication': return _medChannelId;
      case 'mood':       return _moodChannelId;
      case 'weekly':     return _weeklyChannelId;
      case 'missed':     return _missedChannelId;
      default:           return _mealChannelId;
    }
  }

  String _getChannelName(String type) {
    switch (type) {
      case 'meal':       return 'Meal Reminders';
      case 'medication': return 'Medication Alarms';
      case 'mood':       return 'Mood Check-ins';
      case 'weekly':     return 'Weekly Summary';
      case 'missed':     return 'Missed Alerts';
      default:           return 'AutiCare';
    }
  }

  void _handleNotificationNavigation(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    debugPrint('[Notifications] Tapped type: $type');

    final navigator = _navigatorKey?.currentState;
    if (navigator == null) {
      debugPrint('[Notifications] navigatorKey not set — cannot navigate');
      return;
    }

    switch (type) {
      case 'medication':
        navigator.pushNamed(AppRoutes.medication);
        break;
      case 'mood':
        navigator.pushNamed(AppRoutes.moodTrack);
        break;
      case 'meal':
        navigator.pushNamed(AppRoutes.diet);
        break;
      case 'weekly':
        navigator.pushNamed(AppRoutes.progress);
        break;
      default:
        navigator.pushNamed(AppRoutes.home);
        break;
    }
  }
}

@pragma('vm:entry-point')
void _onNotificationTapped(NotificationResponse response) {
  debugPrint('[Notifications] Tapped: ${response.actionId} / ${response.id}');
}