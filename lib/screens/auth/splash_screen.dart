import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/child_provider.dart';
import '../../providers/diet_provider.dart';
import '../../providers/medication_provider.dart';
import '../auth/permission_screen.dart';
import '../../main.dart' show navigatorKey;

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await Future.delayed(const Duration(milliseconds: 2200));
    if (!mounted) return;

    final prefs     = await SharedPreferences.getInstance();
    final permsDone = prefs.getBool('permissions_requested') ?? false;

    if (!mounted) return;

    if (!permsDone && Platform.isAndroid) {
      // ✅ FIX: Navigate to PermissionScreen using pushReplacement.
      // onComplete uses navigatorKey (NOT context) so it never touches
      // the stale unmounted SplashScreen context — which was causing:
      // "This widget has been unmounted" crash on every button tap.
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PermissionScreen(
            onComplete: () {
              // Use navigatorKey — completely avoids stale context.
              // Pushes a fresh SplashScreen which re-runs _initialize()
              // with a brand-new mounted context, sees
              // permissions_requested=true, runs auth flow cleanly.
              navigatorKey.currentState
                  ?.pushReplacementNamed(AppRoutes.splash);
            },
          ),
        ),
      );
      return;
    }

    await _runAuthFlow();
  }

  Future<void> _runAuthFlow() async {
    if (!mounted) return;

    final auth      = context.read<AuthProvider>();
    final childProv = context.read<ChildProvider>();

    await auth.checkAuthState();
    if (!mounted) return;

    if (auth.isAuthenticated) {
      await childProv.loadChild();
      if (!mounted) return;

      if (childProv.child != null) {
        await context.read<DietProvider>().initializeMeals(childProv.child!);
        await context.read<MedicationProvider>()
            .loadMedications(childId: childProv.child!.id);
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      } else {
        Navigator.pushReplacementNamed(context, AppRoutes.childSetup);
      }
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 110, height: 110,
                decoration: BoxDecoration(
                  color:        Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.4), width: 2),
                ),
                child: const Center(
                    child: Text('🧩', style: TextStyle(fontSize: 58))),
              )
                  .animate()
                  .fadeIn(duration: 600.ms)
                  .scale(begin: const Offset(0.5, 0.5)),

              const SizedBox(height: 24),

              const Text(AppStrings.appName,
                  style: TextStyle(
                      color:         Colors.white,
                      fontSize:      36,
                      fontWeight:    FontWeight.w900,
                      fontFamily:    'Nunito',
                      letterSpacing: 1))
                  .animate().fadeIn(delay: 400.ms).slideY(begin: 0.3),

              const SizedBox(height: 8),

              Text(AppStrings.appTagline,
                  style: TextStyle(
                      color:    Colors.white.withOpacity(0.85),
                      fontSize: 14))
                  .animate().fadeIn(delay: 600.ms),

              const SizedBox(height: 60),

              SizedBox(
                width: 36, height: 36,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation(
                      Colors.white.withOpacity(0.7)),
                ),
              ).animate().fadeIn(delay: 800.ms),

              const SizedBox(height: 14),

              Text('Loading your care plan...',
                  style: TextStyle(
                      color:    Colors.white.withOpacity(0.7),
                      fontSize: 13))
                  .animate().fadeIn(delay: 1000.ms),
            ],
          ),
        ),
      ),
    );
  }
}