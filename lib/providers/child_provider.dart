import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/child_model.dart';
import '../services/api_service.dart';

class ChildProvider extends ChangeNotifier {
  ChildModel? _child;
  bool    _isLoading       = false;
  bool    _isSetupComplete = false;
  String? _error;

  final ApiService _api = ApiService();

  ChildModel? get child           => _child;
  bool        get isLoading       => _isLoading;
  bool        get isSetupComplete => _isSetupComplete;
  String?     get error           => _error;

  // ── Load child — backend first, local fallback ────────────────────────────
  Future<void> loadChild() async {
    _isLoading = true;
    notifyListeners();
    try {
      final result = await _api.getChild();
      if (result['success'] == true) {
        final data       = result['data'] as Map<String, dynamic>;
        _child           = ChildModel.fromJson(data['child']);
        _isSetupComplete = true;
        await _cacheLocally(_child!);
      } else {
        await _loadLocal();
      }
    } catch (_) {
      await _loadLocal();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json  = prefs.getString('child_profile');
      if (json != null) {
        _child           = ChildModel.fromJson(jsonDecode(json));
        _isSetupComplete = true;
      } else {
        _isSetupComplete = false;
      }
    } catch (e) {
      _error           = e.toString();
      _isSetupComplete = false;
    }
  }

  Future<void> _cacheLocally(ChildModel child) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('child_profile', jsonEncode(child.toJson()));
    } catch (_) {}
  }

  // ── Save child — MongoDB + local cache ────────────────────────────────────
  Future<bool> saveChild(ChildModel child) async {
    _isLoading = true;
    _error     = null;
    notifyListeners();
    try {
      final result = await _api.saveChild(child);
      if (result['success'] == true) {
        final data = result['data'] as Map<String, dynamic>;
        _child     = ChildModel.fromJson(data['child']);
      } else {
        _child = child;
        _error = result['message'];
      }
      await _cacheLocally(_child!);
      _isSetupComplete = true;
      return true;
    } catch (_) {
      _child           = child;
      _isSetupComplete = true;
      await _cacheLocally(child);
      return true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Update child ──────────────────────────────────────────────────────────
  Future<bool> updateChild(ChildModel child) async {
    _isLoading = true;
    _error     = null;
    notifyListeners();
    try {
      final id = _child?.id ?? '';
      if (id.isNotEmpty) {
        final result = await _api.updateChild(id, child);
        if (result['success'] == true) {
          final data = result['data'] as Map<String, dynamic>;
          _child     = ChildModel.fromJson(data['child']);
        } else {
          _child = child;
          _error = result['message'];
        }
      } else {
        return saveChild(child);
      }
      await _cacheLocally(_child!);
      return true;
    } catch (_) {
      _child = child;
      await _cacheLocally(child);
      return true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> clearChild() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('child_profile');
    _child           = null;
    _isSetupComplete = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}