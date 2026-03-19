import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/meal_model.dart';
import '../models/child_model.dart';
import '../services/nutrition_service.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';

class DietProvider extends ChangeNotifier {
  List<MealModel>              _todayMeals       = [];
  List<MealModel>              _missedMeals      = [];
  List<MealModel>              _rescheduledMeals = [];
  List<MealModel>              _recommendedMeals = [];
  Map<String, List<MealModel>> _weeklyPlan       = {};
  bool                         _isLoading        = false;
  String?                      _error;
  DateTime                     _selectedDate     = DateTime.now();
  ChildModel?                  _currentChild;

  final NutritionService _nutrition = NutritionService();
  final ApiService       _api       = ApiService();

  List<MealModel>              get todayMeals      => _todayMeals;
  List<MealModel>              get missedMeals      => _missedMeals;
  List<MealModel>              get rescheduledMeals => _rescheduledMeals;
  List<MealModel>              get recommendedMeals => _recommendedMeals;
  Map<String, List<MealModel>> get weeklyPlan       => _weeklyPlan;
  bool                         get isLoading        => _isLoading;
  String?                      get error            => _error;
  DateTime                     get selectedDate     => _selectedDate;

  int    get completedToday   => _todayMeals.where((m) => m.isCompleted).length;
  int    get totalToday       => _todayMeals.length;
  double get progressToday    => totalToday == 0 ? 0 : completedToday / totalToday;
  int    get totalCalories    => _todayMeals.fold(0, (s, m) => s + m.calories);
  int    get consumedCalories => _todayMeals
      .where((m) => m.isCompleted)
      .fold(0, (s, m) => s + m.calories);
  int    get missedCount      => _missedMeals.length;

  // ── Protein tracking ──────────────────────────────────────────────────────
  double get totalProteinToday =>
      _todayMeals.fold(0.0, (s, m) => s + m.protein);
  double get consumedProteinToday =>
      _todayMeals.where((m) => m.isCompleted).fold(0.0, (s, m) => s + m.protein);
  double get proteinProgress {
    final target = NutritionService.dailyProteinTarget(
        _currentChild?.ageMonths ?? 36).toDouble();
    return target == 0 ? 0 : (consumedProteinToday / target).clamp(0.0, 1.0);
  }
  double get proteinTarget =>
      NutritionService.dailyProteinTarget(
          _currentChild?.ageMonths ?? 36).toDouble();

  bool get isAllMealsCompleted =>
      _todayMeals.isNotEmpty && _todayMeals.every((m) => m.isCompleted);

  Map<String, dynamic> get nutritionStats {
    final done = _todayMeals.where((m) => m.isCompleted).toList();
    return {
      'protein': done.fold(0.0, (s, m) => s + m.protein),
      'carbs':   done.fold(0.0, (s, m) => s + m.carbs),
      'fat':     done.fold(0.0, (s, m) => s + m.fat),
      'fiber':   done.fold(0.0, (s, m) => s + m.fiber),
      'omega3':  done.fold(0.0, (s, m) => s + m.omega3),
      'calcium': done.fold(0,   (s, m) => s + m.calcium),
      'iron':    done.fold(0.0, (s, m) => s + m.iron),
    };
  }

  // ════════════════════════════════════════════════════════════════════════
  // ── HELPER: today's local storage key ────────────────────────────────────
  // ════════════════════════════════════════════════════════════════════════
  String get _todayKey {
    final d = DateTime.now();
    return 'meals_${d.year}_${d.month}_${d.day}';
  }

  // ════════════════════════════════════════════════════════════════════════
  // ── HELPER: check if today's meals already exist locally ─────────────────
  // ════════════════════════════════════════════════════════════════════════
  Future<List<MealModel>?> _loadTodayFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_todayKey);
      if (saved == null) return null;
      final list = jsonDecode(saved) as List;
      if (list.isEmpty) return null;
      return list
          .map((j) => MealModel.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  // ════════════════════════════════════════════════════════════════════════
  // ── initializeMeals — used on first launch / onboarding ──────────────────
  // ════════════════════════════════════════════════════════════════════════
  Future<void> initializeMeals(ChildModel child) async {
    _currentChild = child;
    _isLoading    = true;
    notifyListeners();

    try {
      final today   = DateTime.now();
      final childId = child.id ?? '';

      // ── 1. Try backend first ──────────────────────────────────────────────
      if (childId.isNotEmpty) {
        final result = await _api.getTodayMeals(childId);
        if (result['success'] == true) {
          final data = result['data'] as Map<String, dynamic>;
          final list = data['meals'] as List<dynamic>;
          if (list.isNotEmpty) {
            _todayMeals = list
                .map((j) => MealModel.fromJson(j as Map<String, dynamic>))
                .toList();
            _checkMissedMeals();
            await _loadWeeklyFromBackend(childId);
            await _loadRescheduledMeals(childId);
            _isLoading = false;
            notifyListeners();
            await _scheduleMealReminders(child.name ?? 'your child');
            return;
          }
        }
      }

      // ── 2. Try today's local cache ────────────────────────────────────────
      final local = await _loadTodayFromLocal();
      if (local != null && local.isNotEmpty) {
        _todayMeals = local;
        _checkMissedMeals();
        _generateRecommendations(child);
        _isLoading = false;
        notifyListeners();
        debugPrint('[DietProvider] initializeMeals: restored from local cache ✅');
        return;
      }

      // ── 3. Generate fresh plan (new day / first time) ─────────────────────
      _todayMeals = _nutrition.generateMealPlan(child, today);
      _weeklyPlan = _nutrition.generateWeeklyPlan(child, today);
      _checkMissedMeals();
      _generateRecommendations(child);

      if (childId.isNotEmpty) {
        await _api.saveMealPlan(childId, _todayMeals, today);
      }
      await _saveLocalStatus();
      await _scheduleMealReminders(child.name ?? 'your child');
      debugPrint('[DietProvider] initializeMeals: generated fresh plan ✅');
    } catch (e) {
      _error = e.toString();
      debugPrint('[DietProvider] initializeMeals error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ════════════════════════════════════════════════════════════════════════
  // ── regenerateMealsForChild — called on home screen load & profile save ──
  // ════════════════════════════════════════════════════════════════════════
  Future<void> regenerateMealsForChild(ChildModel child) async {
    _currentChild = child;

    // ── CRITICAL FIX: If today's meals already exist with progress, ──────────
    // ── restore them instead of overwriting! ─────────────────────────────────
    final local = await _loadTodayFromLocal();
    if (local != null && local.isNotEmpty) {
      _todayMeals = local;
      _checkMissedMeals();
      _generateRecommendations(child);

      // Generate weekly plan in background without overwriting today
      if (_weeklyPlan.isEmpty) {
        _weeklyPlan = _nutrition.generateWeeklyPlan(child, DateTime.now());
      }

      notifyListeners();
      debugPrint('[DietProvider] regenerateMeals: restored today from cache ✅ '
          '(${_todayMeals.where((m) => m.isCompleted).length}/'
          '${_todayMeals.length} completed)');
      return;
    }

    // ── No local cache → generate fresh (new day or first time) ──────────────
    _isLoading = true;
    notifyListeners();

    try {
      final today   = DateTime.now();
      _todayMeals = _nutrition.generateMealPlan(child, today);
      _weeklyPlan = _nutrition.generateWeeklyPlan(child, today);
      _checkMissedMeals();
      _generateRecommendations(child);

      final childId = child.id ?? '';
      if (childId.isNotEmpty) {
        await _api.saveMealPlan(childId, _todayMeals, today);
      }
      await _saveLocalStatus();
      await _scheduleMealReminders(child.name ?? 'your child');

      debugPrint('[DietProvider] regenerateMeals: generated fresh plan ✅ '
          '(${child.name}, ${child.ageMonths}mo, ${child.weight}kg)');
    } catch (e) {
      _error = e.toString();
      debugPrint('[DietProvider] regenerateMeals error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ════════════════════════════════════════════════════════════════════════
  // ── forceRegenerateMeals — only called when profile ACTUALLY changes ──────
  // ── (different age/weight/height than current child) ─────────────────────
  // ════════════════════════════════════════════════════════════════════════
  Future<void> forceRegenerateMealsForChild(ChildModel child) async {
    _currentChild = child;
    _isLoading    = true;
    notifyListeners();

    try {
      final today   = DateTime.now();
      // Clear today's local cache so new meals are generated
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_todayKey);

      _todayMeals = _nutrition.generateMealPlan(child, today);
      _weeklyPlan = _nutrition.generateWeeklyPlan(child, today);
      _checkMissedMeals();
      _generateRecommendations(child);

      final childId = child.id ?? '';
      if (childId.isNotEmpty) {
        await _api.saveMealPlan(childId, _todayMeals, today);
      }
      await _saveLocalStatus();
      await _scheduleMealReminders(child.name ?? 'your child');

      debugPrint('[DietProvider] forceRegenerate: new plan for updated profile ✅');
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Schedule meal reminders ───────────────────────────────────────────────
  Future<void> _scheduleMealReminders(String childName) async {
    for (int i = 0; i < _todayMeals.length; i++) {
      final meal = _todayMeals[i];
      if (meal.isCompleted || meal.isMissed) continue;
      final time = _normalizeMealTime(meal.time);
      if (time != null) {
        await NotificationService.instance.scheduleMealReminder(
          id:        i,
          mealName:  meal.name,
          mealEmoji: meal.emoji,
          time:      time,
          childName: childName,
        );
      }
    }
  }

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
      return '${hour.toString().padLeft(2, '0')}:'
          '${min.toString().padLeft(2, '0')}';
    } catch (_) {
      return null;
    }
  }

  // ── Mark meal completed ───────────────────────────────────────────────────
  Future<void> markMealCompleted(int index) async {
    if (index < 0 || index >= _todayMeals.length) return;
    _todayMeals[index] =
        _todayMeals[index].copyWith(isCompleted: true, isMissed: false);
    _missedMeals.removeWhere((m) => m.name == _todayMeals[index].name);

    await NotificationService.instance.cancelMealReminders(index);
    await NotificationService.instance.showInstant(
      title: '✅ ${_todayMeals[index].emoji} Meal Completed!',
      body:  '${_todayMeals[index].name} marked as done! Great job! 🌟',
      type:  'meal',
    );

    final mealId = _todayMeals[index].id;
    if (mealId != null && mealId.isNotEmpty) {
      await _api.markMealCompleted(mealId);
    }

    // ✅ Always save progress immediately after completion
    await _saveLocalStatus();
    notifyListeners();
    debugPrint('[DietProvider] Meal completed & saved: '
        '${_todayMeals[index].name} ✅');
  }

  // ── Mark meal missed + auto-reschedule ────────────────────────────────────
  Future<void> markMealMissed(int index, ChildModel child) async {
    if (index < 0 || index >= _todayMeals.length) return;
    final meal = _todayMeals[index];
    _todayMeals[index] = meal.copyWith(isMissed: true, isCompleted: false);
    await NotificationService.instance.cancelMealReminders(index);

    final mealId = _todayMeals[index].id;
    if (mealId != null && mealId.isNotEmpty) {
      await _api.markMealMissed(mealId);
    }

    await _rescheduleToNextWeek(meal, child);
    _checkMissedMeals();
    _generateRecommendations(child);

    // ✅ Save progress immediately
    await _saveLocalStatus();
    notifyListeners();
  }

  Future<void> _rescheduleToNextWeek(
      MealModel meal, ChildModel child) async {
    try {
      final nextWeekDate = DateTime.now().add(const Duration(days: 7));
      final childId      = child.id ?? '';
      if (childId.isNotEmpty) {
        final result = await _api.rescheduleMeal(
          mealId:       meal.id ?? '',
          childId:      childId,
          newDate:      nextWeekDate,
          originalMeal: meal,
        );
        if (result['success'] == true) {
          final rescheduled = meal.copyWith(
            isCompleted:   false,
            isMissed:      false,
            scheduledDate: nextWeekDate,
            isRescheduled: true,
          );
          _rescheduledMeals.add(rescheduled);
          final weekKey = nextWeekDate.toIso8601String().split('T')[0];
          _weeklyPlan[weekKey] =
          [...(_weeklyPlan[weekKey] ?? []), rescheduled];
        }
      }
      await NotificationService.instance.showMissedMealRescheduled(
        mealName:  meal.name,
        mealEmoji: meal.emoji,
        newDate:
        '${_getDayName(nextWeekDate.weekday)}, '
            '${nextWeekDate.day} ${_getMonthName(nextWeekDate.month)}',
        childName: child.name ?? 'your child',
      );
    } catch (e) {
      debugPrint('[DietProvider] Reschedule error: $e');
    }
  }

  // ── Auto-detect missed meals ──────────────────────────────────────────────
  void _checkMissedMeals() {
    final now    = DateTime.now();
    _missedMeals = [];
    for (int i = 0; i < _todayMeals.length; i++) {
      final meal = _todayMeals[i];
      if (meal.isCompleted) continue;
      final mealTime = _parseMealTime(meal.time);
      if (mealTime != null &&
          now.isAfter(mealTime.add(const Duration(minutes: 30)))) {
        _todayMeals[i] = meal.copyWith(isMissed: true);
        _missedMeals.add(_todayMeals[i]);
      }
    }
  }

  DateTime? _parseMealTime(String time) {
    try {
      final now   = DateTime.now();
      final parts = time.split(' ');
      final hm    = parts[0].split(':');
      var   hour  = int.parse(hm[0]);
      final min   = int.parse(hm[1]);
      if (parts.length > 1) {
        if (parts[1].toUpperCase() == 'PM' && hour != 12) hour += 12;
        if (parts[1].toUpperCase() == 'AM' && hour == 12) hour  = 0;
      }
      return DateTime(now.year, now.month, now.day, hour, min);
    } catch (_) {
      return null;
    }
  }

  void _generateRecommendations(ChildModel child) {
    final nextWeek    = DateTime.now().add(const Duration(days: 7));
    _recommendedMeals = _nutrition.getRecommendationsForMissed(
        _missedMeals, child, nextWeek);
  }

  Future<void> _loadRescheduledMeals(String childId) async {
    try {
      final result = await _api.getRescheduledMeals(childId);
      if (result['success'] == true) {
        final data = result['data'] as Map<String, dynamic>;
        final list = data['meals'] as List<dynamic>? ?? [];
        _rescheduledMeals = list
            .map((m) => MealModel.fromJson(m as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
  }

  Future<void> _loadWeeklyFromBackend(String childId) async {
    try {
      final result = await _api.getWeeklyMeals(childId);
      if (result['success'] == true) {
        final data    = result['data'] as Map<String, dynamic>;
        final grouped = data['grouped'] as Map<String, dynamic>? ?? {};
        _weeklyPlan   = {};
        grouped.forEach((date, meals) {
          _weeklyPlan[date] = (meals as List)
              .map((m) => MealModel.fromJson(m as Map<String, dynamic>))
              .toList();
        });
      }
    } catch (_) {}
  }

  // ── Save & restore today's meal status locally ────────────────────────────
  Future<void> _saveLocalStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _todayKey,
          jsonEncode(_todayMeals.map((m) => m.toJson()).toList()));
      debugPrint('[DietProvider] Saved ${_todayMeals.length} meals '
          '(${completedToday} completed) to $_todayKey');
    } catch (e) {
      debugPrint('[DietProvider] Save error: $e');
    }
  }

  // ── Public helpers ────────────────────────────────────────────────────────
  List<MealModel> getMealsByCategory(String category) =>
      _todayMeals.where((m) => m.category == category).toList();

  List<MealModel> getMealsForSelectedDay() {
    final key = _selectedDate.toIso8601String().split('T')[0];
    if (_weeklyPlan.containsKey(key)) return _weeklyPlan[key]!;
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return _weeklyPlan[days[_selectedDate.weekday - 1]] ?? [];
  }

  void setSelectedDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
  }

  void refreshMissed() {
    _checkMissedMeals();
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  String _getDayName(int weekday) =>
      ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];

  String _getMonthName(int month) =>
      ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][month - 1];
}