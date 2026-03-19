import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'notification_service.dart';
import 'api_service.dart';

class SchedulerService {
  SchedulerService._();
  static final SchedulerService instance = SchedulerService._();

  final ApiService _api = ApiService();

  // ── Initialize — call this on app start & after login ────────────────────
  Future<void> initializeForChild({
    required String childId,
    required String childName,
  }) async {
    debugPrint('[SchedulerService] Initializing for $childName...');

    // Save FCM token to backend
    await _uploadFCMToken();

    // Load meals and medications from local cache first (fast)
    final meals       = await _loadMealsFromCache();
    final medications = await _loadMedicationsFromCache();

    // Schedule all notifications
    await NotificationService.instance.scheduleAllForChild(
      childName:   childName,
      medications: medications,
      meals:       meals,
    );

    // Schedule mood check-ins
    await NotificationService.instance.scheduleMoodCheckins(
        childName: childName);

    // Schedule weekly summary
    await NotificationService.instance.scheduleWeeklySummary(
        childName: childName);

    // Save last scheduled time
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_scheduled', DateTime.now().toIso8601String());
    await prefs.setString('scheduled_child_id',   childId);
    await prefs.setString('scheduled_child_name', childName);

    debugPrint('[SchedulerService] All notifications scheduled ✅');
  }

  // ── Re-initialize from cache (after phone restart) ───────────────────────
  Future<void> reinitializeFromCache() async {
    try {
      final prefs     = await SharedPreferences.getInstance();
      final childName = prefs.getString('scheduled_child_name');
      final childId   = prefs.getString('scheduled_child_id');

      if (childId == null || childName == null) return;

      final lastScheduled = prefs.getString('last_scheduled');
      if (lastScheduled != null) {
        final last = DateTime.parse(lastScheduled);
        // Only re-schedule if last was more than 1 hour ago
        if (DateTime.now().difference(last).inHours < 1) {
          debugPrint('[SchedulerService] Recently scheduled, skipping');
          return;
        }
      }

      await initializeForChild(childId: childId, childName: childName);
    } catch (e) {
      debugPrint('[SchedulerService] Reinitialize error: $e');
    }
  }

  // ── Schedule single medication alarms (called when med is added/updated) ──
  Future<void> scheduleMedicationAlarms({
    required int         medIndex,
    required String      medName,
    required String      dosage,
    required String      emoji,
    required List<String> times,
    required String      childName,
  }) async {
    // Cancel old alarms first
    await NotificationService.instance.cancelMedicationAlarms(medIndex * 10);

    // Schedule new alarms for each time
    for (int j = 0; j < times.length; j++) {
      await NotificationService.instance.scheduleMedicationAlarm(
        id:        medIndex * 10 + j,
        medName:   medName,
        dosage:    dosage,
        emoji:     emoji,
        time:      times[j],
        childName: childName,
      );
    }
    debugPrint('[SchedulerService] Alarms set for $medName: $times');
  }

  // ── Schedule meal reminders (called when meals are loaded) ────────────────
  Future<void> scheduleMealReminders({
    required List<Map<String, dynamic>> meals,
    required String childName,
  }) async {
    for (int i = 0; i < meals.length; i++) {
      final meal = meals[i];
      if (meal['isCompleted'] == true || meal['isMissed'] == true) continue;

      final rawTime = meal['time'] as String? ?? '';
      final time    = _normalizeMealTime(rawTime);
      if (time == null) continue;

      await NotificationService.instance.scheduleMealReminder(
        id:        i,
        mealName:  meal['name']  as String? ?? 'Meal',
        mealEmoji: meal['emoji'] as String? ?? '🍽️',
        time:      time,
        childName: childName,
      );
    }
    debugPrint('[SchedulerService] Meal reminders scheduled ✅');
  }

  // ── Cancel all and reschedule (call after major data changes) ─────────────
  Future<void> rescheduleAll({
    required String childId,
    required String childName,
  }) async {
    await NotificationService.instance.cancelAll();
    await initializeForChild(childId: childId, childName: childName);
  }

  // ── Upload FCM token to backend ───────────────────────────────────────────
  Future<void> _uploadFCMToken() async {
    try {
      final token = await NotificationService.instance.getFCMToken();
      if (token != null && token.isNotEmpty) {
        await _api.saveFCMToken(token);
        debugPrint('[SchedulerService] FCM token uploaded ✅');
      }
    } catch (e) {
      debugPrint('[SchedulerService] FCM token upload failed: $e');
    }
  }

  // ── Load meals from SharedPreferences cache ───────────────────────────────
  Future<List<Map<String, dynamic>>> _loadMealsFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now();
      final key   = 'meals_${today.year}_${today.month}_${today.day}';
      final saved = prefs.getString(key);
      if (saved != null) {
        final list = jsonDecode(saved) as List;
        return list.cast<Map<String, dynamic>>();
      }
    } catch (_) {}
    return [];
  }

  // ── Load medications from SharedPreferences cache ─────────────────────────
  Future<List<Map<String, dynamic>>> _loadMedicationsFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('medications');
      if (saved != null) {
        final list = jsonDecode(saved) as List;
        return list.cast<Map<String, dynamic>>();
      }
    } catch (_) {}
    return [];
  }

  // ── Normalize meal time "8:00 AM" → "08:00" ──────────────────────────────
  String? _normalizeMealTime(String raw) {
    try {
      final parts = raw.trim().split(' ');
      final hm    = parts[0].split(':');
      var   hour  = int.parse(hm[0]);
      final min   = int.parse(hm[1]);
      if (parts.length > 1) {
        if (parts[1].toUpperCase() == 'PM' && hour != 12) hour += 12;
        if (parts[1].toUpperCase() == 'AM' && hour == 12) hour  = 0;
      }
      return '${hour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
    } catch (_) {
      return null;
    }
  }

  // ── Check if notifications need rescheduling (daily check) ───────────────
  Future<bool> needsRescheduling() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final last  = prefs.getString('last_scheduled');
      if (last == null) return true;
      final lastDate = DateTime.parse(last);
      // Reschedule if last scheduled was yesterday or earlier
      final today = DateTime.now();
      return lastDate.day   != today.day   ||
          lastDate.month != today.month ||
          lastDate.year  != today.year;
    } catch (_) {
      return true;
    }
  }
}