import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/child_provider.dart';
import '../../providers/diet_provider.dart';
import '../../providers/medication_provider.dart';
import '../../widgets/common_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool  _rememberMe = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ── Email Login ────────────────────────────────────────────────────────────
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final auth    = context.read<AuthProvider>();
    final success = await auth.loginWithEmail(
        _emailCtrl.text.trim(), _passCtrl.text);
    if (!mounted) return;

    if (success) {
      await _navigateAfterLogin();
    } else {
      showAppSnackBar(context, auth.errorMsg ?? 'Login failed', isError: true);
      auth.clearError();
    }
  }

  // ── Google Login ───────────────────────────────────────────────────────────
  Future<void> _googleLogin() async {
    final auth    = context.read<AuthProvider>();
    final success = await auth.signInWithGoogle();
    if (!mounted) return;

    if (success) {
      await _navigateAfterLogin();
    } else {
      showAppSnackBar(
          context, auth.errorMsg ?? 'Google sign-in failed', isError: true);
      auth.clearError();
    }
  }

  // ── Navigate after login — check child profile ─────────────────────────────
  Future<void> _navigateAfterLogin() async {
    final childProvider = context.read<ChildProvider>();
    await childProvider.loadChild();

    if (!mounted) return;

    if (childProvider.child != null) {
      await context.read<DietProvider>().initializeMeals(childProvider.child!);
      await context.read<MedicationProvider>().loadMedications();
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.childSetup);
    }
  }

  // ── Forgot Password ────────────────────────────────────────────────────────
  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      showAppSnackBar(context, 'Enter your email first', isError: true);
      return;
    }
    final auth = context.read<AuthProvider>();
    final err  = await auth.resetPassword(email);
    if (!mounted) return;
    if (err == null) {
      showAppSnackBar(context, 'Reset link sent to $email', isSuccess: true);
    } else {
      showAppSnackBar(context, err, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              // ── Top gradient header ──────────────────────────────────────
              Container(
                width:  double.infinity,
                height: size.height * 0.30,
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.only(
                    bottomLeft:  Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 72, height: 72,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                          child: Text('🧩',
                              style: TextStyle(fontSize: 36))),
                    ).animate().scale(
                        duration: 600.ms, curve: Curves.elasticOut),
                    const SizedBox(height: 14),
                    const Text(
                      AppStrings.appName,
                      style: TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w800,
                          color: Colors.white, fontFamily: 'Nunito'),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.appTagline,
                      style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.85)),
                    ),
                  ],
                ),
              ).animate().fadeIn().slideY(begin: -0.1, end: 0),

              // ── Form card ────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    const Text(
                      'Welcome Back! 👋',
                      style: TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          fontFamily: 'Nunito'),
                    ).animate().fadeIn(delay: 50.ms),

                    const SizedBox(height: 4),

                    const Text(
                      'Sign in to manage your child\'s care plan',
                      style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary),
                    ).animate().fadeIn(delay: 100.ms),

                    const SizedBox(height: 28),

                    // ── Form ─────────────────────────────────────────────
                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // Email
                          CustomTextField(
                            label:        'Email Address',
                            hint:         'name@email.com',
                            controller:   _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            prefixIcon:   Icons.email_outlined,
                            validator: (v) {
                              if (v == null || v.isEmpty)
                                return 'Email is required';
                              if (!RegExp(
                                  r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$')
                                  .hasMatch(v))
                                return 'Enter a valid email';
                              return null;
                            },
                          ).animate().fadeIn(delay: 150.ms).slideX(begin: -0.1),

                          const SizedBox(height: 20),

                          // Password
                          CustomTextField(
                            label:      'Password',
                            hint:       'Enter your password',
                            controller: _passCtrl,
                            isPassword: true,
                            prefixIcon: Icons.lock_outline_rounded,
                            validator: (v) {
                              if (v == null || v.isEmpty)
                                return 'Password is required';
                              if (v.length < 6)
                                return 'Min 6 characters required';
                              return null;
                            },
                          ).animate().fadeIn(delay: 200.ms).slideX(begin: -0.1),

                          const SizedBox(height: 12),

                          // Remember me & Forgot password
                          Row(children: [
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _rememberMe = !_rememberMe),
                              child: Row(children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 20, height: 20,
                                  decoration: BoxDecoration(
                                    color: _rememberMe
                                        ? AppColors.primary
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                        color: _rememberMe
                                            ? AppColors.primary
                                            : Colors.grey.shade300,
                                        width: 1.5),
                                  ),
                                  child: _rememberMe
                                      ? const Icon(Icons.check_rounded,
                                      color: Colors.white, size: 14)
                                      : null,
                                ),
                                const SizedBox(width: 8),
                                const Text('Remember me',
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary)),
                              ]),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: _forgotPassword,
                              child: const Text('Forgot password?',
                                  style: TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ]),

                          const SizedBox(height: 24),

                          // Sign In button
                          GradientButton(
                            label:     'Sign In',
                            isLoading: auth.isLoading,
                            onTap:     _login,
                          ).animate().fadeIn(delay: 300.ms),

                          const SizedBox(height: 20),
                          const OrDivider(),
                          const SizedBox(height: 20),

                          // Google Sign In
                          SocialButton(
                            label:     'Continue with Google',
                            iconPath:  'assets/icons/google.png',
                            isLoading: auth.isLoading,
                            onTap:     _googleLogin,
                          ).animate().fadeIn(delay: 400.ms),

                          const SizedBox(height: 32),

                          // Sign up link
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text("Don't have an account?",
                                  style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontSize: 14)),
                              TextButton(
                                onPressed: () => Navigator.pushNamed(
                                    context, AppRoutes.signup),
                                child: const Text('Sign Up',
                                    style: TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14)),
                              ),
                            ],
                          ).animate().fadeIn(delay: 500.ms),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}