import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/child_provider.dart';
import '../../providers/diet_provider.dart';
import '../../providers/medication_provider.dart';
import '../../widgets/common_widgets.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final PageController _pageController = PageController();
  int _step = 0;

  // Step 1
  final _step1Key    = GlobalKey<FormState>();
  final _nameCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();

  // Step 2
  final _step2Key   = GlobalKey<FormState>();
  final _phoneCtrl  = TextEditingController();
  final _ageCtrl    = TextEditingController();
  final _weightCtrl = TextEditingController();
  String _selectedRole   = 'parent';
  String _selectedGender = 'prefer_not_to_say';

  // Step 3
  final List<String> _selectedAllergies = [];
  final List<String> _selectedDietary   = [];

  final List<String> _roles = ['parent', 'caregiver', 'doctor', 'patient'];
  final List<String> _allergyOptions = [
    'Gluten', 'Casein (Dairy)', 'Soy', 'Eggs',
    'Nuts', 'Fish', 'Shellfish', 'Wheat',
  ];
  final List<String> _dietaryOptions = [
    'GFCF Diet', 'Vegetarian', 'Vegan', 'Ketogenic',
    'Feingold Diet', 'SCD Diet', 'Low Sugar', 'Organic Only',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _passCtrl.dispose(); _confirmCtrl.dispose();
    _phoneCtrl.dispose(); _ageCtrl.dispose();
    _weightCtrl.dispose(); _pageController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_step == 0 && !_step1Key.currentState!.validate()) return;
    if (_step == 1 && !_step2Key.currentState!.validate()) return;
    if (_step < 2) {
      setState(() => _step++);
      _pageController.nextPage(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut);
    } else {
      _register();
    }
  }

  void _prevStep() {
    if (_step > 0) {
      setState(() => _step--);
      _pageController.previousPage(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut);
    } else {
      Navigator.pop(context);
    }
  }

  // ── Email Register ────────────────────────────────────────────────────────
  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    final auth    = context.read<AuthProvider>();
    final success = await auth.register(
      name:      _nameCtrl.text.trim(),
      email:     _emailCtrl.text.trim(),
      password:  _passCtrl.text,
      role:      _selectedRole,
      age:       int.tryParse(_ageCtrl.text),
      weight:    double.tryParse(_weightCtrl.text),
      phone:     _phoneCtrl.text.trim(),
      gender:    _selectedGender,
      allergies: _selectedAllergies,
    );
    if (!mounted) return;
    if (success) {
      showAppSnackBar(context, 'Account created! Welcome 🎉', isSuccess: true);
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      // ✅ FIX 3: after register go to child setup, not home
      Navigator.pushReplacementNamed(context, AppRoutes.childSetup);
    } else {
      showAppSnackBar(context, auth.errorMsg ?? 'Registration failed',
          isError: true);
      auth.clearError();
    }
  }

  // ── Google Sign Up — with child check ────────────────────────────────────
  Future<void> _googleSignUp() async {
    final auth    = context.read<AuthProvider>();
    final success = await auth.signInWithGoogle();
    if (!mounted) return;

    if (success) {
      // ✅ FIX 4: check child profile before navigating
      final childProv = context.read<ChildProvider>();
      await childProv.loadChild();
      if (!mounted) return;

      if (childProv.child != null) {
        await context.read<DietProvider>()
            .initializeMeals(childProv.child!);
        await context.read<MedicationProvider>()
            .loadMedications(childId: childProv.child!.id);
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      } else {
        // New Google user — needs child setup
        Navigator.pushReplacementNamed(context, AppRoutes.childSetup);
      }
    } else {
      if (!mounted) return;
      showAppSnackBar(context, auth.errorMsg ?? 'Google sign-in failed',
          isError: true);
      auth.clearError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ───────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft:  Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Column(
                children: [
                  Row(children: [
                    GestureDetector(
                      onTap: _prevStep,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color:        Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 18),
                      ),
                    ),
                    const Expanded(
                      child: Text('Create Account',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize:   18,
                              fontWeight: FontWeight.w700,
                              color:      Colors.white,
                              fontFamily: 'Nunito')),
                    ),
                    Text('${_step + 1}/3',
                        style: TextStyle(
                            color:      Colors.white.withOpacity(0.85),
                            fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 16),

                  // Progress bar
                  Row(
                    children: List.generate(3, (i) => Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: i < 2 ? 6 : 0),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: 4,
                          decoration: BoxDecoration(
                            color: i <= _step
                                ? Colors.white
                                : Colors.white.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    )),
                  ),

                  const SizedBox(height: 10),
                  Text(
                      _step == 0 ? 'Account Information'
                          : _step == 1 ? 'Personal Details'
                          : 'Dietary Preferences',
                      style: TextStyle(
                          color:    Colors.white.withOpacity(0.85),
                          fontSize: 13)),
                ],
              ),
            ),

            // ── Pages ─────────────────────────────────────────────────────
            Expanded(
              child: PageView(
                controller: _pageController,
                physics:    const NeverScrollableScrollPhysics(),
                children: [
                  _buildStep1(),
                  _buildStep2(),
                  _buildStep3(),
                ],
              ),
            ),

            // ── Bottom Button ─────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                children: [
                  GradientButton(
                    label:     _step == 2 ? 'Create Account' : 'Continue',
                    isLoading: auth.isLoading,
                    onTap:     _nextStep,
                  ),
                  if (_step == 0) ...[
                    const SizedBox(height: 16),
                    const OrDivider(),
                    const SizedBox(height: 16),
                    SocialButton(
                      label:     'Sign up with Google',
                      iconPath:  'assets/icons/google.png',
                      isLoading: auth.isLoading,
                      onTap:     _googleSignUp,  // ✅ uses fixed method
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Already have an account?',
                            style: TextStyle(
                                color:    Colors.grey.shade500,
                                fontSize: 14)),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Sign In',
                              style: TextStyle(
                                  color:      AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize:   14)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Step 1: Account Info ──────────────────────────────────────────────────
  Widget _buildStep1() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
    child: Form(
      key: _step1Key,
      child: Column(
        children: [
          CustomTextField(
            label:      'Full Name',
            hint:       'John Doe',
            controller: _nameCtrl,
            prefixIcon: Icons.person_outline_rounded,
            validator:  (v) => (v == null || v.trim().isEmpty)
                ? 'Name is required' : null,
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 18),
          CustomTextField(
            label:        'Email Address',
            hint:         'name@email.com',
            controller:   _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            prefixIcon:   Icons.email_outlined,
            validator: (v) {
              if (v == null || v.isEmpty) return 'Email is required';
              if (!RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v))
                return 'Enter a valid email';
              return null;
            },
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 18),
          CustomTextField(
            label:      'Password',
            hint:       'Min. 8 characters',
            controller: _passCtrl,
            isPassword: true,
            prefixIcon: Icons.lock_outline_rounded,
            validator: (v) {
              if (v == null || v.isEmpty) return 'Password is required';
              if (v.length < 8) return 'Min 8 characters required';
              if (!RegExp(r'(?=.*[A-Z])').hasMatch(v))
                return 'Include at least 1 uppercase letter';
              if (!RegExp(r'(?=.*[0-9])').hasMatch(v))
                return 'Include at least 1 number';
              return null;
            },
          ).animate().fadeIn(delay: 300.ms),
          const SizedBox(height: 18),
          CustomTextField(
            label:      'Confirm Password',
            hint:       'Re-enter password',
            controller: _confirmCtrl,
            isPassword: true,
            prefixIcon: Icons.lock_outline_rounded,
            validator:  (v) =>
            v != _passCtrl.text ? 'Passwords do not match' : null,
          ).animate().fadeIn(delay: 400.ms),
          const SizedBox(height: 20),
          _buildRoleSelector().animate().fadeIn(delay: 500.ms),
        ],
      ),
    ),
  );

  Widget _buildRoleSelector() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('I am a',
          style: TextStyle(
              fontSize:   13,
              fontWeight: FontWeight.w600,
              color:      AppColors.textSecondary)),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount:  2,
        shrinkWrap:      true,
        physics:         const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing:  10,
        childAspectRatio: 3.2,
        children: _roles.map((role) {
          final selected = _selectedRole == role;
          final icons    = {
            'parent':    '👨‍👩‍👧',
            'caregiver': '👩‍⚕️',
            'doctor':    '🩺',
            'patient':   '🧩',
          };
          return GestureDetector(
            onTap: () => setState(() => _selectedRole = role),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: selected
                        ? AppColors.primary
                        : Colors.grey.shade200,
                    width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(icons[role]!, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 6),
                  Text(role[0].toUpperCase() + role.substring(1),
                      style: TextStyle(
                          fontSize:   13,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    ],
  );

  // ── Step 2: Personal Details ──────────────────────────────────────────────
  Widget _buildStep2() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
    child: Form(
      key: _step2Key,
      child: Column(
        children: [
          CustomTextField(
            label:        'Phone Number (Optional)',
            hint:         '+91 98765 43210',
            controller:   _phoneCtrl,
            keyboardType: TextInputType.phone,
            prefixIcon:   Icons.phone_outlined,
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: CustomTextField(
              label:        'Age',
              hint:         'Years',
              controller:   _ageCtrl,
              keyboardType: TextInputType.number,
              prefixIcon:   Icons.cake_outlined,
            ).animate().fadeIn(delay: 200.ms)),
            const SizedBox(width: 14),
            Expanded(child: CustomTextField(
              label:        'Weight (kg)',
              hint:         'kg',
              controller:   _weightCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              prefixIcon:   Icons.monitor_weight_outlined,
            ).animate().fadeIn(delay: 300.ms)),
          ]),
          const SizedBox(height: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Gender',
                  style: TextStyle(
                      fontSize:   13,
                      fontWeight: FontWeight.w600,
                      color:      AppColors.textSecondary)),
              const SizedBox(height: 10),
              Row(children: [
                ['male',              '👦 Male'],
                ['female',            '👧 Female'],
                ['prefer_not_to_say', '🤝 Prefer not'],
              ].map((g) {
                final selected = _selectedGender == g[0];
                return Expanded(child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedGender = g[0]),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : Colors.grey.shade200),
                      ),
                      child: Text(g[1],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize:   12,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary)),
                    ),
                  ),
                ));
              }).toList()),
            ],
          ).animate().fadeIn(delay: 400.ms),
        ],
      ),
    ),
  );

  // ── Step 3: Dietary Preferences ───────────────────────────────────────────
  Widget _buildStep3() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildChipSelector(
          label:    '⚠️ Allergies',
          subtitle: 'Select all that apply',
          items:    _allergyOptions,
          selected: _selectedAllergies,
          color:    AppColors.error,
        ).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 24),
        _buildChipSelector(
          label:    '🥗 Dietary Preferences',
          subtitle: 'Choose your dietary approach',
          items:    _dietaryOptions,
          selected: _selectedDietary,
          color:    AppColors.secondary,
        ).animate().fadeIn(delay: 200.ms),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color:        const Color(0xFFEEF4FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: AppColors.primaryLight.withOpacity(0.4)),
          ),
          child: Row(children: [
            const Text('ℹ️', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(child: Text(
              'Your dietary info helps us create a personalised autism-friendly meal plan. You can update this anytime.',
              style: TextStyle(
                  fontSize: 13,
                  color:    AppColors.textSecondary,
                  height:   1.5),
            )),
          ]),
        ).animate().fadeIn(delay: 300.ms),
      ],
    ),
  );

  Widget _buildChipSelector({
    required String       label,
    required String       subtitle,
    required List<String> items,
    required List<String> selected,
    required Color        color,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize:   15,
                  fontWeight: FontWeight.w700,
                  color:      AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(subtitle,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: items.map((item) {
              final isSelected = selected.contains(item);
              return GestureDetector(
                onTap: () => setState(() =>
                isSelected ? selected.remove(item) : selected.add(item)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? color.withOpacity(0.12)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: isSelected ? color : Colors.grey.shade200,
                        width: 1.5),
                  ),
                  child: Text(item,
                      style: TextStyle(
                          fontSize:   13,
                          fontWeight: FontWeight.w500,
                          color: isSelected
                              ? color
                              : AppColors.textSecondary)),
                ),
              );
            }).toList(),
          ),
        ],
      );
}
