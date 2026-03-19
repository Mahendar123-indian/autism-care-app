import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../models/child_model.dart';
import '../models/meal_model.dart';
import '../models/medication_model.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  static const String _baseUrl = AppStrings.baseUrl;

  // ── Get stored JWT token ───────────────────────────────────────────────
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  // ── Base headers ──────────────────────────────────────────────────────
  Future<Map<String, String>> _headers() async {
    final token = await _getToken();
    return {
      'Content-Type':  'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ── Handle response ───────────────────────────────────────────────────
  Map<String, dynamic> _handleResponse(http.Response res) {
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return {'success': true, 'data': body};
    }
    return {
      'success': false,
      'message': body['message'] ?? 'Request failed',
    };
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── CHILD PROFILE ─────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> saveChild(ChildModel child) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/child'),
        headers: await _headers(),
        body: jsonEncode(child.toJson()),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getChild() async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/child'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> updateChild(
      String childId, ChildModel child) async {
    try {
      final res = await http.put(
        Uri.parse('$_baseUrl/child/$childId'),
        headers: await _headers(),
        body: jsonEncode(child.toJson()),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── MEALS ─────────────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> saveMealPlan(
      String childId, List<MealModel> meals, DateTime date) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/meals/bulk'),
        headers: await _headers(),
        body: jsonEncode({
          'childId': childId,
          'date':    date.toIso8601String(),
          'meals':   meals.map((m) => m.toJson()).toList(),
        }),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getTodayMeals(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/meals/today/$childId'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getWeeklyMeals(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/meals/week/$childId'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getMissedMeals(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/meals/missed/$childId'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getRecommendedMeals(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/meals/recommended/$childId'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> markMealCompleted(String mealId) async {
    try {
      final res = await http.patch(
        Uri.parse('$_baseUrl/meals/$mealId/complete'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> markMealMissed(String mealId) async {
    try {
      final res = await http.patch(
        Uri.parse('$_baseUrl/meals/$mealId/miss'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getMealStats(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/meals/stats/$childId'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── MEDICATIONS ───────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> saveMedicationsBulk(
      String childId, List<MedicationModel> medications) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/medications/bulk'),
        headers: await _headers(),
        body: jsonEncode({
          'childId':     childId,
          'medications': medications.map((m) => m.toJson()).toList(),
        }),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getMedications(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/medications/$childId'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> addMedication(
      String childId, MedicationModel medication) async {
    try {
      final body = medication.toJson()..['childId'] = childId;
      final res  = await http.post(
        Uri.parse('$_baseUrl/medications'),
        headers: await _headers(),
        body: jsonEncode(body),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> markMedicationTaken(
      String medicationId, {String? note}) async {
    try {
      final res = await http.patch(
        Uri.parse('$_baseUrl/medications/$medicationId/taken'),
        headers: await _headers(),
        body: jsonEncode({'note': note ?? ''}),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> toggleMedication(String medicationId) async {
    try {
      final res = await http.patch(
        Uri.parse('$_baseUrl/medications/$medicationId/toggle'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteMedication(String medicationId) async {
    try {
      final res = await http.delete(
        Uri.parse('$_baseUrl/medications/$medicationId'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getMedicationStats(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/medications/$childId/stats/today'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // ── Update medication times (for alarm rescheduling) ──────────────────
  Future<Map<String, dynamic>> updateMedicationTimes(
      String medId, List<String> times) async {
    try {
      final res = await http.put(
        Uri.parse('$_baseUrl/medications/$medId'),
        headers: await _headers(),
        body: jsonEncode({'times': times}),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── MOOD ──────────────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> logMood(Map<String, dynamic> moodData) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/mood'),
        headers: await _headers(),
        body: jsonEncode(moodData),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getMoodHistory(
      String childId, {int limit = 30}) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/mood/$childId?limit=$limit'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getTodayMood(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/mood/$childId/today'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getWeeklyMood(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/mood/$childId/weekly'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getMoodStats(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/mood/$childId/stats'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── PROGRESS ──────────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getWeeklyProgress(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/progress/$childId/weekly'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getTodayProgress(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/progress/$childId/today'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── NOTIFICATIONS ─────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════

  // Save FCM token to backend
  Future<void> saveFCMToken(String token) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/notifications/token'),
        headers: await _headers(),
        body: jsonEncode({'fcmToken': token}),
      );
      _handleResponse(res);
    } catch (_) {}
  }

  // Get rescheduled meals for next week
  Future<Map<String, dynamic>> getRescheduledMeals(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/notifications/rescheduled/$childId'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // Reschedule a missed meal to a new date
  Future<Map<String, dynamic>> rescheduleMeal({
    required String   mealId,
    required String   childId,
    required DateTime newDate,
    required dynamic  originalMeal,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/notifications/reschedule'),
        headers: await _headers(),
        body: jsonEncode({
          'mealId':  mealId,
          'childId': childId,
          'newDate': newDate.toIso8601String(),
        }),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // Get weekly summary and send push notification
  Future<Map<String, dynamic>> getWeeklySummary(String childId) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/notifications/weekly-summary/$childId'),
        headers: await _headers(),
        body: jsonEncode({}),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // Send a test push notification
  Future<Map<String, dynamic>> sendTestNotification() async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/notifications/test'),
        headers: await _headers(),
        body: jsonEncode({
          'title': '🌟 AutiCare Test',
          'body':  'Notifications are working perfectly!',
          'type':  'general',
        }),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // Get notification history (missed + rescheduled)
  Future<Map<String, dynamic>> getNotificationHistory(String childId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/notifications/history/$childId'),
        headers: await _headers(),
      );
      return _handleResponse(res);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }
}