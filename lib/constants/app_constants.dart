import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color primary       = Color(0xFF5B8DEF);
  static const Color primaryLight  = Color(0xFF8BAAEF);
  static const Color secondary     = Color(0xFF7EC8A4);
  static const Color accent        = Color(0xFFFF8C69);
  static const Color background    = Color(0xFFF8F9FF);
  static const Color success       = Color(0xFF4CAF50);
  static const Color error         = Color(0xFFE53935);
  static const Color warning       = Color(0xFFFFA726);
  static const Color info          = Color(0xFF29B6F6);
  static const Color textPrimary   = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint      = Color(0xFF9CA3AF);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF3A6BE0), Color(0xFF5B8DEF)],
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFFF0F4FF), Color(0xFFF8F9FF)],
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
  );

  static List<BoxShadow> get softShadow => [
    BoxShadow(
        color:      Colors.black.withOpacity(0.08),
        blurRadius: 20,
        offset:     const Offset(0, 4)),
  ];

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
        color:      Colors.black.withOpacity(0.05),
        blurRadius: 12,
        offset:     const Offset(0, 2)),
  ];
}

class AppTheme {
  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
        seedColor:  AppColors.primary,
        brightness: Brightness.light),
    fontFamily:             GoogleFonts.nunito().fontFamily,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation:       0),
    textTheme: TextTheme(
      displayLarge: GoogleFonts.nunito(
          fontSize:   32,
          fontWeight: FontWeight.w800,
          color:      AppColors.textPrimary),
      headlineLarge: GoogleFonts.nunito(
          fontSize:   24,
          fontWeight: FontWeight.w700,
          color:      AppColors.textPrimary),
      headlineMedium: GoogleFonts.nunito(
          fontSize:   18,
          fontWeight: FontWeight.w700,
          color:      AppColors.textPrimary),
      headlineSmall: GoogleFonts.nunito(
          fontSize:   16,
          fontWeight: FontWeight.w600,
          color:      AppColors.textPrimary),
      bodyLarge:  GoogleFonts.nunito(fontSize: 16, color: AppColors.textPrimary),
      bodyMedium: GoogleFonts.nunito(fontSize: 14, color: AppColors.textSecondary),
      bodySmall:  GoogleFonts.nunito(fontSize: 12, color: AppColors.textHint),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14)),
        padding:   const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        elevation: 0,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled:    true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:   BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:   BorderSide(color: Colors.grey.shade200)),
      focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide:   BorderSide(color: AppColors.primary, width: 2)),
      contentPadding: const EdgeInsets.symmetric(
          horizontal: 16, vertical: 14),
    ),
  );
}

class AppStrings {
  static const String appName    = 'AutiCare';
  static const String appTagline = 'Autism Care & Dietary Management';

  // ── Production Backend URL (Google Cloud Run — permanent) ────────────────
  static const String baseUrl =
      'https://autism-care-backend-712724327932.asia-south1.run.app/api';

  // ── Auth ──────────────────────────────────────────────────────────────────
  static const String authLogin  = '$baseUrl/auth/login';
  static const String authSignup = '$baseUrl/auth/signup';
  static const String authGoogle = '$baseUrl/auth/google';
  static const String authMe     = '$baseUrl/auth/me';

  // ── Child ─────────────────────────────────────────────────────────────────
  static const String childBase  = '$baseUrl/child';

  // ── Meals ─────────────────────────────────────────────────────────────────
  static const String mealsBase  = '$baseUrl/meals';
  static const String mealsBulk  = '$baseUrl/meals/bulk';

  // ── Medications (core) ────────────────────────────────────────────────────
  static const String medicationsBase = '$baseUrl/medications';
  static const String medicationsBulk = '$baseUrl/medications/bulk';

  // ── Medications (Feature 2 — Scanner) ────────────────────────────────────
  static String medicationPhoto(String medId) =>
      '$baseUrl/medications/$medId/photo';

  // ── Medications (Feature 3 — Analytics) ──────────────────────────────────
  static String medicationAnalytics(String childId, {int days = 30}) =>
      '$baseUrl/medications/$childId/analytics?days=$days';

  // ── Medications (Feature 4 — Dosage Calculator) ───────────────────────────
  static String medicationDosage(String medId) =>
      '$baseUrl/medications/$medId/dosage';

  // ── Medications (Feature 5 — Prescription) ────────────────────────────────
  static String medicationPrescription(String medId) =>
      '$baseUrl/medications/$medId/prescription';

  // ── Medications (Feature 6 — Refill Tracker) ─────────────────────────────
  static String medicationRefill(String medId) =>
      '$baseUrl/medications/$medId/refill';
  static String medicationRefillStatus(String childId) =>
      '$baseUrl/medications/$childId/refill/status';

  // ── Medications (Feature 7 — History) ────────────────────────────────────
  static String medicationHistory(String childId,
      {int limit = 100, int page = 1}) =>
      '$baseUrl/medications/$childId/history?limit=$limit&page=$page';

  // ── Medications (mark taken / toggle / delete / update) ──────────────────
  static String medicationTaken(String medId)   =>
      '$baseUrl/medications/$medId/taken';
  static String medicationToggle(String medId)  =>
      '$baseUrl/medications/$medId/toggle';
  static String medicationById(String medId)    =>
      '$baseUrl/medications/$medId';
  static String medicationStats(String childId) =>
      '$baseUrl/medications/$childId/stats/today';
  static String medicationList(String childId)  =>
      '$baseUrl/medications/$childId';

  // ── Mood ──────────────────────────────────────────────────────────────────
  static const String moodBase     = '$baseUrl/mood';

  // ── Progress ──────────────────────────────────────────────────────────────
  static const String progressBase = '$baseUrl/progress';

  // ── Notifications ─────────────────────────────────────────────────────────
  static const String notificationsToken = '$baseUrl/notifications/token';
  static const String notificationsTest  = '$baseUrl/notifications/test';
  static String notificationsHistory(String childId) =>
      '$baseUrl/notifications/history/$childId';
  static String notificationsRescheduled(String childId) =>
      '$baseUrl/notifications/rescheduled/$childId';
  static String notificationsWeeklySummary(String childId) =>
      '$baseUrl/notifications/weekly-summary/$childId';
}

// ══════════════════════════════════════════════════════════════════════════
// ── App Routes ─────────────────────────────────────────────────────────────
// ══════════════════════════════════════════════════════════════════════════
class AppRoutes {
  // ── Core routes ───────────────────────────────────────────────────────────
  static const String splash      = '/';
  static const String onboarding  = '/onboarding';
  static const String login       = '/login';
  static const String signup      = '/signup';
  static const String childSetup  = '/child-setup';
  static const String home        = '/home';
  static const String diet        = '/diet';
  static const String mealDetail  = '/meal-detail';
  static const String medication  = '/medication';
  static const String profile     = '/profile';
  static const String moodTrack   = '/mood';
  static const String progress    = '/progress';

  // ── ✅ NEW: Permissions route ─────────────────────────────────────────────
  // Used if you ever want to navigate to a standalone permissions screen.
  // The splash screen handles permissions inline so this is for future use.
  static const String permissions = '/permissions';

  // ── Medication feature routes ─────────────────────────────────────────────
  // All use Navigator.push (MaterialPageRoute) directly — named routes
  // kept here for reference only.
  static const String aiSuggestions        = '/medication/ai-suggestions';
  static const String medicationScanner    = '/medication/scanner';
  static const String medicationAnalytics  = '/medication/analytics';
  static const String dosageCalculator     = '/medication/dosage-calculator';
  static const String prescriptionUpload   = '/medication/prescription';
  static const String refillTracker        = '/medication/refill';
  static const String medicationHistory    = '/medication/history';
  static const String naturalRemedies      = '/medication/natural-remedies';
  static const String medicationTimePicker = '/medication/time-picker';
}