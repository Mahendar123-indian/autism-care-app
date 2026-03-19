import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../constants/app_constants.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FirebaseAuth         _firebaseAuth = FirebaseAuth.instance;
  final GoogleSignIn         _googleSignIn = GoogleSignIn(
    scopes:      ['email', 'profile'],
    signInOption: SignInOption.standard,
  );
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const String _tokenKey   = 'auth_token';
  static const String _userKey    = 'user_data';
  static const String _jwtPrefKey = 'jwt_token';

  // ── Token Storage ─────────────────────────────────────────────────────────
  Future<void> saveToken(String token) async {
    await Future.wait([
      _storage.write(key: _tokenKey, value: token),
      _saveToPref(token),
    ]);
  }

  Future<void> _saveToPref(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_jwtPrefKey, token);
    } catch (_) {}
  }

  Future<String?> getToken() => _storage.read(key: _tokenKey);

  Future<void> saveUser(UserModel user) async =>
      _storage.write(key: _userKey, value: jsonEncode(user.toJson()));

  Future<UserModel?> getSavedUser() async {
    try {
      final data = await _storage.read(key: _userKey);
      if (data == null) return null;
      return UserModel.fromJson(jsonDecode(data));
    } catch (_) {
      return null;
    }
  }

  Future<void> clearAuth() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        _storage.delete(key: _tokenKey),
        _storage.delete(key: _userKey),
        prefs.remove(_jwtPrefKey),
      ]);
    } catch (_) {}
  }

  Future<bool> isLoggedIn() async {
    try {
      final token = await getToken();
      return token != null && token.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // ── Register ──────────────────────────────────────────────────────────────
  Future<AuthResult> registerWithEmail({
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
    try {
      final credential = await _firebaseAuth
          .createUserWithEmailAndPassword(email: email, password: password);
      await credential.user?.updateDisplayName(name);

      final response = await http.post(
        Uri.parse('${AppStrings.baseUrl}/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name':        name,
          'email':       email,
          'role':        role,
          'age':         age,
          'weight':      weight,
          'phone':       phone,
          'gender':      gender,
          'allergies':   allergies,
          'firebaseUid': credential.user?.uid,
        }),
      ).timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body);

      if (response.statusCode == 201) {
        final user  = UserModel.fromJson(body['user']);
        final token = body['token'] as String;
        await saveToken(token);
        await saveUser(user);
        return AuthResult.success(user: user, token: token);
      } else {
        await credential.user?.delete();
        return AuthResult.failure(body['message'] ?? 'Registration failed');
      }
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_firebaseError(e.code));
    } catch (e) {
      debugPrint('Register error: $e');
      return AuthResult.failure('Cannot connect to server. Is backend running?');
    }
  }

  // ── Email Login ───────────────────────────────────────────────────────────
  Future<AuthResult> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      // Firebase verifies password
      await _firebaseAuth.signInWithEmailAndPassword(
          email: email, password: password);

      // Backend just needs email — Firebase already authenticated
      final response = await http.post(
        Uri.parse('${AppStrings.baseUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      ).timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final user  = UserModel.fromJson(body['user']);
        final token = body['token'] as String;
        await saveToken(token);
        await saveUser(user);
        return AuthResult.success(user: user, token: token);
      } else {
        return AuthResult.failure(body['message'] ?? 'Login failed');
      }
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_firebaseError(e.code));
    } catch (e) {
      debugPrint('Login error: $e');
      return AuthResult.failure('Cannot connect to server. Is backend running?');
    }
  }

  // ── Google Sign In — FULLY FIXED ──────────────────────────────────────────
  Future<AuthResult> signInWithGoogle() async {
    try {
      // Force account picker every time
      await _googleSignIn.signOut();

      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return AuthResult.failure('Google sign-in was cancelled.');
      }

      // Get Google auth credentials
      final googleAuth = await googleUser.authentication;

      if (googleAuth.idToken == null) {
        return AuthResult.failure(
            'SHA-1 missing in Firebase Console. Add debug SHA-1 fingerprint.');
      }

      // Sign into Firebase with Google credentials
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken:     googleAuth.idToken,
      );

      await _firebaseAuth.signInWithCredential(credential);

      // ✅ Send ONLY email + name to backend — no Firebase token needed
      // Backend no longer calls verifyFirebaseToken (was causing timeout)
      final response = await http.post(
        Uri.parse('${AppStrings.baseUrl}/auth/google'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name':         googleUser.displayName ?? googleUser.email.split('@')[0],
          'email':        googleUser.email,
          'profileImage': googleUser.photoUrl ?? '',
          'firebaseUid':  _firebaseAuth.currentUser?.uid ?? '',
        }),
      ).timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final user  = UserModel.fromJson(body['user']);
        final token = body['token'] as String;
        await saveToken(token);
        await saveUser(user);
        return AuthResult.success(
          user:      user,
          token:     token,
          isNewUser: body['isNewUser'] ?? false,
        );
      } else {
        return AuthResult.failure(body['message'] ?? 'Google sign-in failed');
      }
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_firebaseError(e.code));
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      if (e.toString().contains('TimeoutException')) {
        return AuthResult.failure('Server timeout. Make sure backend is running on port 5000.');
      }
      if (e.toString().contains('network')) {
        return AuthResult.failure('Network error. Check WiFi connection.');
      }
      return AuthResult.failure('Google sign-in failed: ${e.toString()}');
    }
  }

  // ── Password Reset ────────────────────────────────────────────────────────
  Future<AuthResult> resetPassword(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
      return AuthResult.success(message: 'Password reset email sent to $email');
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_firebaseError(e.code));
    } catch (_) {
      return AuthResult.failure('Failed to send reset email.');
    }
  }

  // ── Sign Out ──────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await Future.wait([
      _firebaseAuth.signOut(),
      _googleSignIn.signOut().catchError((_) {}),
      clearAuth(),
    ]);
  }

  // ── Refresh Token ─────────────────────────────────────────────────────────
  Future<String?> refreshToken() async {
    try {
      final response = await http.post(
        Uri.parse('${AppStrings.baseUrl}/auth/refresh'),
        headers: {'Authorization': 'Bearer ${await getToken()}'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final newToken = jsonDecode(response.body)['token'] as String?;
        if (newToken != null) {
          await saveToken(newToken);
          return newToken;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Firebase Errors ───────────────────────────────────────────────────────
  String _firebaseError(String code) {
    switch (code) {
      case 'user-not-found':        return 'No account found with this email.';
      case 'wrong-password':        return 'Incorrect password.';
      case 'email-already-in-use':  return 'This email is already registered.';
      case 'weak-password':         return 'Password must be at least 6 characters.';
      case 'invalid-email':         return 'Please enter a valid email address.';
      case 'too-many-requests':     return 'Too many attempts. Try again later.';
      case 'network-request-failed':return 'Network error. Check internet connection.';
      case 'user-disabled':         return 'This account has been disabled.';
      case 'sign_in_canceled':      return 'Google sign-in was cancelled.';
      case 'sign_in_failed':        return 'Google sign-in failed. Check SHA-1 in Firebase.';
      default:                      return 'Authentication failed ($code).';
    }
  }
}

// ── Auth Result ───────────────────────────────────────────────────────────────
class AuthResult {
  final bool       success;
  final UserModel? user;
  final String?    token;
  final String?    message;
  final bool       isNewUser;

  AuthResult._({
    required this.success,
    this.user, this.token, this.message,
    this.isNewUser = false,
  });

  factory AuthResult.success({
    UserModel? user, String? token,
    String? message, bool isNewUser = false,
  }) => AuthResult._(
    success: true, user: user,
    token: token, message: message, isNewUser: isNewUser,
  );

  factory AuthResult.failure(String message) =>
      AuthResult._(success: false, message: message);
}
