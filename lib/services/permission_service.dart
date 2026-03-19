import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  PermissionService._();
  static final PermissionService instance = PermissionService._();

  // Each permission is in its own try/catch.
  // Settings-page permissions (exact alarm, overlay, battery) are
  // fire-and-forget — we open the page and move on immediately.
  // Awaiting them would suspend the app until the user comes back
  // from settings, which makes the Allow button appear frozen.
  Future<void> requestAllPermissions(BuildContext context) async {
    if (!Platform.isAndroid) return;

    // 1. POST_NOTIFICATIONS — inline dialog, safe to await
    try {
      final status = await Permission.notification.status;
      if (!status.isGranted) {
        await Permission.notification.request();
        debugPrint('[PermissionService] POST_NOTIFICATIONS requested');
      }
    } catch (e) {
      debugPrint('[PermissionService] POST_NOTIFICATIONS error: $e');
    }

    // 2. SCHEDULE_EXACT_ALARM — opens system settings page on Android 12+
    //    fire-and-forget so button flow is never blocked
    try {
      final android = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        // requestNotificationsPermission is an inline dialog — safe to await
        await android.requestNotificationsPermission();

        final canSchedule = await android.canScheduleExactNotifications();
        if (canSchedule == false) {
          // Do NOT await — this opens a settings page
          android.requestExactAlarmsPermission().catchError((e) {
            debugPrint('[PermissionService] exactAlarm settings error: $e');
          });
          debugPrint('[PermissionService] Exact alarm settings page opened');
        }
      }
    } catch (e) {
      debugPrint('[PermissionService] Exact alarm block error: $e');
    }

    // 3. SYSTEM_ALERT_WINDOW — settings page, fire-and-forget
    try {
      final status = await Permission.systemAlertWindow.status;
      if (!status.isGranted) {
        Permission.systemAlertWindow.request().catchError((e) {
          debugPrint('[PermissionService] overlay error: $e');
        });
        debugPrint('[PermissionService] Overlay settings page opened');
      }
    } catch (e) {
      debugPrint('[PermissionService] overlay block error: $e');
    }

    // 4. IGNORE_BATTERY_OPTIMIZATIONS — settings page on OEM, fire-and-forget
    try {
      final status = await Permission.ignoreBatteryOptimizations.status;
      if (!status.isGranted) {
        Permission.ignoreBatteryOptimizations.request().catchError((e) {
          debugPrint('[PermissionService] battery error: $e');
        });
        debugPrint('[PermissionService] Battery optimization page opened');
      }
    } catch (e) {
      debugPrint('[PermissionService] battery block error: $e');
    }

    debugPrint('[PermissionService] requestAllPermissions completed ✅');
  }

  // ── Check status ──────────────────────────────────────────────────────────
  Future<Map<String, bool>> checkPermissionStatus() async {
    if (!Platform.isAndroid) {
      return {
        'notifications':        true,
        'exactAlarm':           true,
        'fullScreen':           true,
        'batteryOptimizations': true,
      };
    }

    bool notifications = false;
    bool exactAlarm    = true;
    bool fullScreen    = false;
    bool battery       = false;

    try { notifications = await Permission.notification.isGranted; } catch (_) {}
    try { fullScreen    = await Permission.systemAlertWindow.isGranted; } catch (_) {}
    try { battery       = await Permission.ignoreBatteryOptimizations.isGranted; } catch (_) {}
    try {
      final android = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        exactAlarm = await android.canScheduleExactNotifications() ?? true;
      }
    } catch (_) {}

    return {
      'notifications':        notifications,
      'exactAlarm':           exactAlarm,
      'fullScreen':           fullScreen,
      'batteryOptimizations': battery,
    };
  }

  Future<void> openSettings() async {
    try { await openAppSettings(); } catch (_) {}
  }
}