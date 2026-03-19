import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/medication_model.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../services/ai_medication_service.dart';

class MedicationProvider extends ChangeNotifier {
  List<MedicationModel> _medications    = [];
  List<MedicationModel> _aiSuggestions  = [];
  bool                  _isLoading      = false;
  bool                  _isAILoading    = false;
  String?               _error;
  String?               _childId;
  String                _childName      = 'your child';
  double                _childWeightKg  = 15.0;
  int                   _childAgeMonths = 36;
  String                _autismSeverity = 'moderate';

  final ApiService          _api = ApiService();
  final AIMedicationService _ai  = AIMedicationService.instance;

  // ✅ Must match _slotsPerMedication in notification_service.dart
  // and _maxSlotsPerMedication in medication_time_picker.dart — all 100.
  static const int _slotsPerMedication = 100;

  List<MedicationModel> get medications    => _medications;
  List<MedicationModel> get aiSuggestions  => _aiSuggestions;
  bool                  get isLoading      => _isLoading;
  bool                  get isAILoading    => _isAILoading;
  String?               get error          => _error;
  double                get childWeightKg  => _childWeightKg;
  int                   get childAgeMonths => _childAgeMonths;

  int    get totalToday    => _medications.where((m) => m.isActive).length;
  int    get takenToday    => _medications.where((m) => m.isActive && m.isTakenToday).length;
  double get progressToday => totalToday == 0 ? 0 : takenToday / totalToday;

  List<MedicationModel> get needsRefillList =>
      _medications.where((m) => m.needsRefill).toList();

  double get overallWeeklyAdherence {
    final active = _medications.where((m) => m.isActive).toList();
    if (active.isEmpty) return 0.0;
    return active.map((m) => m.weeklyAdherence).reduce((a, b) => a + b) / active.length;
  }

  int get currentStreak {
    int streak = 0;
    for (int d = 0; d < 30; d++) {
      final day = DateTime.now().subtract(Duration(days: d));
      final allTaken = _medications.where((m) => m.isActive).every((m) =>
          m.takenAt.any((t) =>
          t.year == day.year && t.month == day.month && t.day == day.day));
      if (allTaken && _medications.where((m) => m.isActive).isNotEmpty) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  MedicationModel? get nextMedication {
    final now = DateTime.now();
    MedicationModel? next;
    Duration? minDiff;
    for (final med in _medications) {
      if (!med.isActive || med.isTakenToday) continue;
      for (final time in med.times) {
        final parts   = time.split(':');
        final hour    = int.parse(parts[0]);
        final min     = int.parse(parts[1]);
        final medTime = DateTime(now.year, now.month, now.day, hour, min);
        if (medTime.isAfter(now)) {
          final diff = medTime.difference(now);
          if (minDiff == null || diff < minDiff) { minDiff = diff; next = med; }
        }
      }
    }
    return next;
  }

  String get nextMedicationTime {
    final med = nextMedication;
    if (med == null) return 'All done today! 🎉';
    final now = DateTime.now();
    for (final time in med.times) {
      final parts   = time.split(':');
      final hour    = int.parse(parts[0]);
      final min     = int.parse(parts[1]);
      final medTime = DateTime(now.year, now.month, now.day, hour, min);
      if (medTime.isAfter(now)) {
        final diff = medTime.difference(now);
        return diff.inHours > 0
            ? 'in ${diff.inHours}h ${diff.inMinutes % 60}m'
            : 'in ${diff.inMinutes}m';
      }
    }
    return 'Due soon';
  }

  List<MedicationModel> get missedMedicationsToday {
    final now    = DateTime.now();
    final missed = <MedicationModel>[];
    for (final med in _medications) {
      if (!med.isActive || med.isTakenToday) continue;
      for (final time in med.times) {
        final parts   = time.split(':');
        final hour    = int.parse(parts[0]);
        final min     = int.parse(parts[1]);
        final medTime = DateTime(now.year, now.month, now.day, hour, min);
        if (now.isAfter(medTime.add(const Duration(minutes: 30)))) {
          missed.add(med);
          break;
        }
      }
    }
    return missed;
  }

  List<Map<String, dynamic>> get last7DaysAdherence {
    final result = <Map<String, dynamic>>[];
    const days   = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    for (int d = 6; d >= 0; d--) {
      final day = DateTime.now().subtract(Duration(days: d));
      int taken = 0, total = 0;
      for (final med in _medications) {
        if (!med.isActive) continue;
        total += med.times.length;
        taken += med.takenAt.where((t) =>
        t.year == day.year && t.month == day.month && t.day == day.day).length;
      }
      result.add({
        'date':      day,
        'taken':     taken,
        'total':     total,
        'adherence': total == 0 ? 0.0 : taken / total,
        'dayName':   days[day.weekday - 1],
      });
    }
    return result;
  }

  List<Map<String, dynamic>> getMonthlyAdherence() {
    final result = <Map<String, dynamic>>[];
    for (int d = 29; d >= 0; d--) {
      final day = DateTime.now().subtract(Duration(days: d));
      int taken = 0, total = 0;
      for (final med in _medications) {
        if (!med.isActive) continue;
        total += med.times.length;
        taken += med.takenAt.where((t) =>
        t.year == day.year && t.month == day.month && t.day == day.day).length;
      }
      result.add({
        'date':      day,
        'taken':     taken,
        'total':     total,
        'adherence': total == 0 ? 0.0 : taken / total,
      });
    }
    return result;
  }

  // ── Load ──────────────────────────────────────────────────────────────────
  Future<void> loadMedications({
    String? childId, String? childName,
    double? weightKg, int? ageMonths, String? autismSeverity,
  }) async {
    if (childId        != null) _childId        = childId;
    if (childName      != null) _childName      = childName;
    if (weightKg       != null) _childWeightKg  = weightKg;
    if (ageMonths      != null) _childAgeMonths = ageMonths;
    if (autismSeverity != null) _autismSeverity = autismSeverity;
    _isLoading = true;
    notifyListeners();
    try {
      final id = _childId ?? await _getStoredChildId();
      if (id != null && id.isNotEmpty) {
        final result = await _api.getMedications(id);
        if (result['success'] == true) {
          final data = result['data'] as Map<String, dynamic>;
          final list = data['medications'] as List<dynamic>;
          if (list.isNotEmpty) {
            _medications = list
                .map((j) => MedicationModel.fromJson(j as Map<String, dynamic>))
                .toList();
            _isLoading = false;
            notifyListeners();
            await _scheduleAllAlarms();
            _checkRefillAlerts();
            return;
          }
        }
      }
      await _loadLocal();
    } catch (e) {
      _error = e.toString();
      await _loadLocal();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── AI Suggestions ────────────────────────────────────────────────────────
  Future<void> loadAISuggestions({List<String> concerns = const []}) async {
    _isAILoading = true;
    notifyListeners();
    try {
      _aiSuggestions = await _ai.getSuggestions(
        ageMonths:      _childAgeMonths,
        weightKg:       _childWeightKg,
        autismSeverity: _autismSeverity,
        currentMeds:    _medications.map((m) => m.name).toList(),
        concerns:       concerns,
      );
    } catch (e) {
      debugPrint('[MedicationProvider] AI error: $e');
    } finally {
      _isAILoading = false;
      notifyListeners();
    }
  }

  Future<void> addAISuggestion(MedicationModel s) async {
    await addMedication(s);
    _aiSuggestions.removeWhere((m) => m.name == s.name);
    notifyListeners();
  }

  // ── Mark Taken ────────────────────────────────────────────────────────────
  Future<void> markMedicationTaken(int index, {String? note, String? mood}) async {
    if (index < 0 || index >= _medications.length) return;
    final med = _medications[index];
    final now = DateTime.now();
    _medications[index] = med.copyWith(
      takenAt:      [...med.takenAt, now],
      takenHistory: [...med.takenHistory, {'date': now.toIso8601String(), 'note': note ?? '', 'mood': mood ?? ''}],
      remainingQuantity: med.remainingQuantity != null
          ? (med.remainingQuantity! - 1).clamp(0, 9999) : null,
    );
    notifyListeners();
    // ✅ FIX: was index * 10 — now correctly uses * 100
    await NotificationService.instance.cancelAllAlarmsForMedication(
      index,
      maxSlots: _slotsPerMedication,
    );
    await NotificationService.instance.showInstant(
      title: '✅ ${med.emoji} ${med.name} Given!',
      body:  '${med.name} (${med.dosage}) for $_childName 🌟',
      type:  'medication',
    );
    if (_medications[index].needsRefill) {
      await NotificationService.instance.showInstant(
        title: '🔴 Refill: ${med.name}',
        body:  'Only ${_medications[index].remainingQuantity} left!',
        type:  'missed',
      );
    }
    if (med.id != null && med.id!.isNotEmpty) {
      await _api.markMedicationTaken(med.id!, note: note);
    }
    await _saveLocal();
  }

  // ── Add ───────────────────────────────────────────────────────────────────
  Future<void> addMedication(MedicationModel medication) async {
    _isLoading = true;
    notifyListeners();
    try {
      final id = _childId ?? await _getStoredChildId();
      if (id != null && id.isNotEmpty) {
        final result = await _api.addMedication(id, medication);
        if (result['success'] == true) {
          final newMed = MedicationModel.fromJson(
              (result['data'] as Map<String, dynamic>)['medication'] as Map<String, dynamic>);
          _medications.add(newMed);
          final idx = _medications.length - 1;
          for (int j = 0; j < newMed.times.length; j++) {
            // ✅ FIX: was idx * 10 + j
            await NotificationService.instance.scheduleMedicationAlarm(
              id: idx * _slotsPerMedication + j, medName: newMed.name, dosage: newMed.dosage,
              emoji: newMed.emoji, time: newMed.times[j], childName: _childName,
            );
          }
        } else {
          _medications.add(medication);
        }
      } else {
        _medications.add(medication);
      }
      await _saveLocal();
    } catch (_) {
      _medications.add(medication);
      await _saveLocal();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Update helpers ────────────────────────────────────────────────────────
  Future<void> updateMedication(int index, MedicationModel updated) async {
    if (index < 0 || index >= _medications.length) return;
    // ✅ FIX: was cancelMedicationAlarms(index * 10)
    await NotificationService.instance.cancelAllAlarmsForMedication(
      index,
      maxSlots: _slotsPerMedication,
    );
    _medications[index] = updated;
    notifyListeners();
    for (int j = 0; j < updated.times.length; j++) {
      // ✅ FIX: was index * 10 + j
      await NotificationService.instance.scheduleMedicationAlarm(
        id: index * _slotsPerMedication + j, medName: updated.name, dosage: updated.dosage,
        emoji: updated.emoji, time: updated.times[j], childName: _childName,
      );
    }
    if (updated.id != null) await _api.updateMedicationTimes(updated.id!, updated.times);
    await _saveLocal();
  }

  Future<void> updateMedicationTimes(int index, List<String> newTimes) async {
    if (index < 0 || index >= _medications.length) return;
    final med = _medications[index];
    // ✅ FIX: was cancelMedicationAlarms(index * 10)
    await NotificationService.instance.cancelAllAlarmsForMedication(
      index,
      maxSlots: _slotsPerMedication,
    );
    _medications[index] = med.copyWith(times: newTimes);
    notifyListeners();
    for (int j = 0; j < newTimes.length; j++) {
      // ✅ FIX: was index * 10 + j
      await NotificationService.instance.scheduleMedicationAlarm(
        id: index * _slotsPerMedication + j, medName: med.name, dosage: med.dosage,
        emoji: med.emoji, time: newTimes[j], childName: _childName,
      );
    }
    if (med.id != null) await _api.updateMedicationTimes(med.id!, newTimes);
    await _saveLocal();
  }

  Future<void> updateRefill(int index, {
    required int totalQuantity, required int remainingQuantity, required int refillAlertAt,
  }) async {
    if (index < 0 || index >= _medications.length) return;
    _medications[index] = _medications[index].copyWith(
      totalQuantity: totalQuantity, remainingQuantity: remainingQuantity,
      refillAlertAt: refillAlertAt, lastRefillDate: DateTime.now(),
    );
    notifyListeners();
    await _saveLocal();
  }

  Future<void> updatePrescription(int index, {
    String? prescriptionUrl, String? doctorName, DateTime? prescribedDate,
  }) async {
    if (index < 0 || index >= _medications.length) return;
    _medications[index] = _medications[index].copyWith(
      prescriptionUrl: prescriptionUrl, doctorName: doctorName,
      prescribedDate: prescribedDate,
    );
    notifyListeners();
    await _saveLocal();
  }

  Future<void> updateMedicationPhoto(int index, String photoPath) async {
    if (index < 0 || index >= _medications.length) return;
    _medications[index] = _medications[index].copyWith(photoUrl: photoPath);
    notifyListeners();
    await _saveLocal();
  }

  Future<void> removeMedication(int index) async {
    if (index < 0 || index >= _medications.length) return;
    final med = _medications[index];
    // ✅ FIX: was cancelMedicationAlarms(index * 10)
    await NotificationService.instance.cancelAllAlarmsForMedication(
      index,
      maxSlots: _slotsPerMedication,
    );
    _medications.removeAt(index);
    notifyListeners();
    if (med.id != null) await _api.deleteMedication(med.id!);
    await _saveLocal();
  }

  Future<void> toggleActive(int index) async {
    if (index < 0 || index >= _medications.length) return;
    final med       = _medications[index];
    final nowActive = !med.isActive;
    _medications[index] = med.copyWith(isActive: nowActive);
    notifyListeners();
    if (nowActive) {
      for (int j = 0; j < med.times.length; j++) {
        // ✅ FIX: was index * 10 + j
        await NotificationService.instance.scheduleMedicationAlarm(
          id: index * _slotsPerMedication + j, medName: med.name, dosage: med.dosage,
          emoji: med.emoji, time: med.times[j], childName: _childName,
        );
      }
    } else {
      // ✅ FIX: was cancelMedicationAlarms(index * 10)
      await NotificationService.instance.cancelAllAlarmsForMedication(
        index,
        maxSlots: _slotsPerMedication,
      );
    }
    if (med.id != null) await _api.toggleMedication(med.id!);
    await _saveLocal();
  }

  // ── AI helpers ────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> checkInteractions() =>
      _ai.checkInteractions(_medications.where((m) => m.isActive).map((m) => m.name).toList());

  Future<Map<String, dynamic>> calculateDosage({required String name, required String type}) =>
      _ai.calculateDosage(medicationName: name, weightKg: _childWeightKg,
          ageMonths: _childAgeMonths, type: type);

  Future<Map<String, dynamic>> getNaturalRemedies(String name, String concern) =>
      _ai.getNaturalRemedies(medicationName: name, concern: concern, ageMonths: _childAgeMonths);

  Future<Map<String, dynamic>> identifyMedication(String name) =>
      _ai.identifyMedication(name);

  // ── Private ───────────────────────────────────────────────────────────────
  Future<void> _scheduleAllAlarms() async {
    for (int i = 0; i < _medications.length; i++) {
      final med = _medications[i];
      if (!med.isActive || med.isTakenToday) continue;
      for (int j = 0; j < med.times.length; j++) {
        // ✅ FIX: was i * 10 + j
        await NotificationService.instance.scheduleMedicationAlarm(
          id: i * _slotsPerMedication + j, medName: med.name, dosage: med.dosage,
          emoji: med.emoji, time: med.times[j], childName: _childName,
        );
      }
    }
  }

  void _checkRefillAlerts() {
    for (final med in _medications) {
      if (med.needsRefill) {
        NotificationService.instance.showInstant(
          title: '🔴 Refill: ${med.name}',
          body:  'Only ${med.remainingQuantity} left!',
          type:  'missed',
        );
      }
    }
  }

  Future<String?> _getStoredChildId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json  = prefs.getString('child_profile');
      if (json == null) return null;
      final map   = jsonDecode(json) as Map<String, dynamic>;
      _childName      = map['name']          as String? ?? 'your child';
      _childWeightKg  = (map['weight']       ?? 15.0).toDouble();
      _autismSeverity = map['autismSeverity'] as String? ?? 'moderate';
      final dob       = map['dateOfBirth']   as String?;
      if (dob != null) {
        _childAgeMonths = (DateTime.now().difference(DateTime.parse(dob)).inDays / 30).round();
      }
      return map['_id'] as String? ?? map['id'] as String?;
    } catch (_) { return null; }
  }

  Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('medications');
      if (saved != null) {
        final list   = jsonDecode(saved) as List;
        _medications = list.map((j) => MedicationModel.fromJson(j as Map<String, dynamic>)).toList();
      }
    } catch (_) { _medications = []; }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _saveLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('medications',
          jsonEncode(_medications.map((m) => m.toJson()).toList()));
    } catch (_) {}
  }

  void clearError() { _error = null; notifyListeners(); }
}