import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'constants/app_constants.dart';
import 'providers/auth_provider.dart';
import 'providers/child_provider.dart';
import 'providers/diet_provider.dart';
import 'providers/medication_provider.dart';
import 'services/notification_service.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/diet/diet_screen.dart';
import 'screens/diet/meal_detail_screen.dart';
import 'screens/medication/medication_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/profile/child_profile_setup.dart';
import 'screens/mood/mood_screen.dart';
import 'screens/progress/progress_screen.dart';
import 'models/meal_model.dart';

// ── Global navigator key ──────────────────────────────────────────────────────
// Passed to both MaterialApp and NotificationService so that tapping a
// notification can navigate to the correct screen even when the app is
// in the background or closed.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ── Background FCM handler ────────────────────────────────────────────────────
// MUST be a top-level function (not a class method) with @pragma for AOT builds.
// Defined HERE only — notification_service.dart must NOT redefine this function.
// If it is defined in two places you will get a compile-time duplicate error.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Re-initialise Firebase because this runs in a separate isolate where
  // Firebase has not been set up yet.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint('[FCM Background] Message received: ${message.messageId}');
  // Do NOT call NotificationService here — the plugin is not initialised
  // in the background isolate. The system handles showing the notification.
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialise Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 2. Register background FCM handler BEFORE any other Firebase call.
  //    This must be called before FirebaseMessaging is used anywhere else.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // 3. Initialise local notifications + FCM foreground listeners.
  //    Wrapped in try/catch so SERVICE_NOT_AVAILABLE on devices without
  //    Google Play Services does NOT crash the app.
  try {
    // ✅ FIX: Pass navigatorKey so NotificationService can navigate to the
    // correct screen when the user taps a notification (medication screen,
    // mood screen, etc.). Without this, _handleNotificationNavigation()
    // has no way to push a route and can only debugPrint.
    await NotificationService.instance.initialize(
      navigatorKey: navigatorKey,
    );
  } catch (e, st) {
    debugPrint('[NotificationService] Initialization failed (non-fatal): $e');
    debugPrint('$st');
  }

  runApp(const AutismCareApp());
}

class AutismCareApp extends StatelessWidget {
  const AutismCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ChildProvider()),
        ChangeNotifierProvider(create: (_) => DietProvider()),
        ChangeNotifierProvider(create: (_) => MedicationProvider()),
      ],
      child: MaterialApp(
        title:                      AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme:                      AppTheme.lightTheme,
        // ✅ navigatorKey wired into MaterialApp so NotificationService
        // can push named routes from outside the widget tree.
        navigatorKey:               navigatorKey,
        initialRoute:               AppRoutes.splash,
        routes: {
          AppRoutes.splash:     (_) => const SplashScreen(),
          AppRoutes.onboarding: (_) => const OnboardingScreen(),
          AppRoutes.login:      (_) => const LoginScreen(),
          AppRoutes.signup:     (_) => const SignupScreen(),
          AppRoutes.childSetup: (_) => const ChildProfileSetupScreen(),
          AppRoutes.home:       (_) => const HomeScreen(),
          AppRoutes.diet:       (_) => const DietScreen(),
          AppRoutes.medication: (_) => const MedicationScreen(),
          AppRoutes.profile:    (_) => const ProfileScreen(),
          AppRoutes.moodTrack:  (_) => const MoodScreen(),
          AppRoutes.progress:   (_) => const ProgressScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == AppRoutes.mealDetail) {
            return MaterialPageRoute(
              builder: (_) =>
                  MealDetailScreen(meal: settings.arguments as MealModel),
            );
          }
          return MaterialPageRoute(builder: (_) => const SplashScreen());
        },
      ),
    );
  }
}