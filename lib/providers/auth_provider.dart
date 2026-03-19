import 'dart:async';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

// ✅ NOTE: Token is saved to BOTH FlutterSecureStorage AND SharedPreferences
// inside AuthService.saveToken() directly. No duplicate saving needed here.

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  AuthStatus _status    = AuthStatus.initial;
  UserModel? _user;
  String?    _errorMsg;
  bool       _isNewUser = false;

  // ── Retry state for Google Sign-In ────────────────────────────────────────
  int  _googleRetryCount = 0;
  static const int _maxGoogleRetries = 2;

  AuthStatus get status          => _status;
  UserModel? get user            => _user;
  String?    get errorMsg        => _errorMsg;
  bool       get isLoading       => _status == AuthStatus.loading;
  bool       get isNewUser       => _isNewUser;
  bool       get isAuthenticated => _status == AuthStatus.authenticated;

  // ── Check Auth State ──────────────────────────────────────────────────────
  Future<void> checkAuthState() async {
    _status = AuthStatus.loading;
    notifyListeners();
    try {
      final loggedIn = await _authService.isLoggedIn()
          .timeout(const Duration(seconds: 10), onTimeout: () => false);
      if (loggedIn) {
        _user   = await _authService.getSavedUser();
        _status = AuthStatus.authenticated;
      } else {
        _status = AuthStatus.unauthenticated;
      }
    } catch (_) {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  // ── Register ──────────────────────────────────────────────────────────────
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
    int?    age,
    double? weight,
    String? phone,
    String? gender,
    List<String> allergies = const [],
  }) async {
    _setLoading();
    try {
      final result = await _authService.registerWithEmail(
        name:      name,
        email:     email,
        password:  password,
        role:      role,
        age:       age,
        weight:    weight,
        phone:     phone,
        gender:    gender,
        allergies: allergies,
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw TimeoutException('Registration timed out. Check your connection.'),
      );
      if (result.success) {
        _user   = result.user;
        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      } else {
        _setError(result.message ?? 'Registration failed');
        return false;
      }
    } on TimeoutException catch (e) {
      _setError(e.message ?? 'Request timed out. Please try again.');
      return false;
    } catch (e) {
      _setError(_friendlyError(e.toString()));
      return false;
    }
  }

  // ── Login with Email ──────────────────────────────────────────────────────
  Future<bool> loginWithEmail(String email, String password) async {
    _setLoading();
    try {
      final result = await _authService.loginWithEmail(
        email:    email,
        password: password,
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw TimeoutException('Login timed out. Check your connection.'),
      );
      if (result.success) {
        _user   = result.user;
        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      } else {
        _setError(result.message ?? 'Login failed');
        return false;
      }
    } on TimeoutException catch (e) {
      _setError(e.message ?? 'Request timed out. Please try again.');
      return false;
    } catch (e) {
      _setError(_friendlyError(e.toString()));
      return false;
    }
  }

  // ── Google Sign In — with timeout + auto-retry ────────────────────────────
  Future<bool> signInWithGoogle() async {
    _setLoading();
    _googleRetryCount = 0;

    while (_googleRetryCount <= _maxGoogleRetries) {
      try {
        debugPrint('[AuthProvider] Google sign-in attempt ${_googleRetryCount + 1}');

        final result = await _authService.signInWithGoogle().timeout(
          const Duration(seconds: 30), // increased from 15 → 30s
          onTimeout: () {
            debugPrint('[AuthProvider] Google sign-in timed out on attempt ${_googleRetryCount + 1}');
            throw TimeoutException(
              _googleRetryCount < _maxGoogleRetries
                  ? 'Sign-in is slow. Retrying...'
                  : 'Google sign-in timed out. Please check your internet connection and try again.',
            );
          },
        );

        if (result.success) {
          _user             = result.user;
          _isNewUser        = result.isNewUser;
          _status           = AuthStatus.authenticated;
          _googleRetryCount = 0;
          debugPrint('[AuthProvider] Google sign-in succeeded');
          notifyListeners();
          return true;
        } else {
          // Non-timeout failure (cancelled, no account, etc.) — don't retry
          _setError(_friendlyGoogleError(result.message ?? 'Google sign-in failed'));
          _googleRetryCount = 0;
          return false;
        }
      } on TimeoutException catch (e) {
        _googleRetryCount++;
        if (_googleRetryCount > _maxGoogleRetries) {
          // All retries exhausted
          _setError(
            'Google sign-in timed out after $_maxGoogleRetries retries.\n'
                'Please check your internet connection or try email sign-in.',
          );
          _googleRetryCount = 0;
          return false;
        }
        // Brief pause before retry
        debugPrint('[AuthProvider] Retrying Google sign-in... (${e.message})');
        await Future.delayed(const Duration(seconds: 2));
        // Keep _status as loading and notify so UI shows retry message
        _errorMsg = 'Retrying... (attempt ${_googleRetryCount + 1})';
        notifyListeners();
        continue;
      } catch (e) {
        final msg = e.toString();
        debugPrint('[AuthProvider] Google sign-in error: $msg');

        // User cancelled — silent fail, just go back to unauthenticated
        if (_isUserCancelled(msg)) {
          _status           = AuthStatus.unauthenticated;
          _errorMsg         = null;
          _googleRetryCount = 0;
          notifyListeners();
          return false;
        }

        // Any other error — don't retry
        _setError(_friendlyGoogleError(msg));
        _googleRetryCount = 0;
        return false;
      }
    }

    // Should never reach here, but safety net
    _setError('Google sign-in failed. Please try again.');
    return false;
  }

  // ── Reset Password ────────────────────────────────────────────────────────
  Future<String?> resetPassword(String email) async {
    _setLoading();
    try {
      final result = await _authService.resetPassword(email).timeout(
        const Duration(seconds: 20),
        onTimeout: () => throw TimeoutException('Request timed out.'),
      );
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      if (result.success) return null;
      return result.message;
    } on TimeoutException catch (e) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return e.message;
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return _friendlyError(e.toString());
    }
  }

  // ── Sign Out ──────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    _setLoading();
    try {
      await _authService.signOut()
          .timeout(const Duration(seconds: 10), onTimeout: () {});
    } catch (_) {
      // Always sign out locally even if network call fails
    }
    _user   = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  void updateUser(UserModel user) {
    _user = user;
    notifyListeners();
  }

  void clearError() {
    _errorMsg = null;
    if (_status == AuthStatus.error) {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  void _setLoading() {
    _status   = AuthStatus.loading;
    _errorMsg = null;
    notifyListeners();
  }

  void _setError(String msg) {
    _status   = AuthStatus.error;
    _errorMsg = msg;
    notifyListeners();
  }

  /// Returns true if the exception indicates the user manually cancelled.
  bool _isUserCancelled(String error) {
    final lower = error.toLowerCase();
    return lower.contains('cancelled')
        || lower.contains('canceled')
        || lower.contains('sign_in_cancelled')
        || lower.contains('sign_in_canceled')
        || lower.contains('network_error') == false && lower.contains('cancel');
  }

  /// Maps raw error strings to user-friendly Google sign-in messages.
  String _friendlyGoogleError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('network') || lower.contains('socket') || lower.contains('connection')) {
      return 'Network error. Please check your Wi-Fi and try again.';
    }
    if (lower.contains('sign_in_failed') || lower.contains('10:')) {
      return 'Google sign-in failed (error 10).\n'
          'Please add the SHA-1 fingerprint to your Firebase project.';
    }
    if (lower.contains('account') && lower.contains('exist')) {
      return 'No account found for this Google profile. Please register first.';
    }
    if (lower.contains('api_not_available')) {
      return 'Google Play Services not available on this device.';
    }
    if (lower.contains('internal_error') || lower.contains('12500')) {
      return 'Google sign-in internal error. Try again or use email sign-in.';
    }
    if (lower.contains('12501')) {
      // 12501 = sign-in cancelled by user — handled silently above,
      // but just in case it leaks through
      return '';
    }
    return 'Google sign-in failed. Please try email sign-in instead.';
  }

  /// Maps generic error strings to user-friendly messages.
  String _friendlyError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('timeout') || lower.contains('timed out')) {
      return 'Request timed out. Please check your connection and try again.';
    }
    if (lower.contains('network') || lower.contains('socket') || lower.contains('connection refused')) {
      return 'Cannot reach server. Make sure the backend is running on 172.22.94.15:5000.';
    }
    if (lower.contains('unauthorized') || lower.contains('401')) {
      return 'Invalid email or password.';
    }
    if (lower.contains('already') && lower.contains('exist')) {
      return 'An account with this email already exists.';
    }
    if (lower.contains('not found') || lower.contains('404')) {
      return 'Account not found. Please register first.';
    }
    return 'Something went wrong. Please try again.';
  }
}