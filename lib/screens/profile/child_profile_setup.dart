import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../models/child_model.dart';
import '../../providers/child_provider.dart';
import '../../providers/diet_provider.dart';
import '../../providers/medication_provider.dart';

class ChildProfileSetupScreen extends StatefulWidget {
  const ChildProfileSetupScreen({super.key});

  @override
  State<ChildProfileSetupScreen> createState() =>
      _ChildProfileSetupScreenState();
}

class _ChildProfileSetupScreenState extends State<ChildProfileSetupScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final _nameController   = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();

  int    _ageYears  = 3;
  int    _ageMonths = 0;
  String _gender    = 'male';

  final List<String> _selectedAllergies    = [];
  final List<String> _selectedRestrictions = [];

  final List<String> _allergyOptions = [
    'Dairy', 'Egg', 'Gluten', 'Peanut',
    'Tree nut', 'Fish', 'Soy', 'Shellfish',
  ];

  final List<String> _restrictionOptions = [
    'Vegetarian', 'Vegan', 'No spicy food',
    'No processed sugar', 'Gluten free',
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < 2) {
      if (_currentPage == 0 && _nameController.text.trim().isEmpty) {
        _showError("Please enter child's name");
        return;
      }
      if (_currentPage == 1) {
        if (_weightController.text.isEmpty ||
            _heightController.text.isEmpty) {
          _showError('Please enter weight and height');
          return;
        }
        final weight = double.tryParse(_weightController.text);
        final height = double.tryParse(_heightController.text);
        if (weight == null || weight < 5 || weight > 30) {
          _showError('Please enter valid weight (5-30 kg)');
          return;
        }
        if (height == null || height < 60 || height > 130) {
          _showError('Please enter valid height (60-130 cm)');
          return;
        }
      }
      _pageController.nextPage(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut);
      setState(() => _currentPage++);
    } else {
      _saveProfile();
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppColors.error,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ✅ Profile saved → FORCE new meal plan based on new age/weight/height
  Future<void> _saveProfile() async {
    final child = ChildModel(
      name:                _nameController.text.trim(),
      ageMonths:           (_ageYears * 12) + _ageMonths,
      weight:              double.parse(_weightController.text),
      height:              double.parse(_heightController.text),
      gender:              _gender,
      allergies:           _selectedAllergies
          .map((a) => a.toLowerCase()).toList(),
      dietaryRestrictions: _selectedRestrictions
          .map((r) => r.toLowerCase()).toList(),
    );

    final childProvider = context.read<ChildProvider>();
    final saved = await childProvider.saveChild(child);

    if (saved && mounted) {
      // ✅ FIXED: forceRegenerateMealsForChild clears old cache and
      // generates a brand-new meal plan based on updated profile.
      // Use this on profile save so new age/weight/height takes effect.
      await context.read<DietProvider>().forceRegenerateMealsForChild(child);

      await context.read<MedicationProvider>().loadMedications(
        childId:        child.id,
        weightKg:       child.weight,
        ageMonths:      child.ageMonths,
        autismSeverity: 'moderate',
      );
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } else if (mounted) {
      _showError('Failed to save profile. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildProgressIndicator(),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics:    const NeverScrollableScrollPhysics(),
                children: [
                  _buildPage1BasicInfo(),
                  _buildPage2PhysicalInfo(),
                  _buildPage3DietaryInfo(),
                ],
              ),
            ),
            _buildBottomButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    decoration: const BoxDecoration(
      gradient: AppColors.primaryGradient,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
    ),
    child: Column(
      children: [
        const Text('👶', style: TextStyle(fontSize: 40)),
        const SizedBox(height: 6),
        const Text(
          "Child's Profile Setup",
          style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.w800,
              color: Colors.white, fontFamily: 'Nunito'),
        ),
        const SizedBox(height: 4),
        Text(
          "We'll create a personalized meal plan just for your child!",
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 12, color: Colors.white.withOpacity(0.85)),
        ),
      ],
    ),
  );

  Widget _buildProgressIndicator() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
    child: Row(
      children: List.generate(3, (i) {
        final isActive   = i == _currentPage;
        final isComplete = i < _currentPage;
        return Expanded(
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width:  isActive ? 32 : 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isComplete
                      ? AppColors.success
                      : isActive
                      ? AppColors.primary
                      : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: isComplete
                      ? const Icon(Icons.check,
                      color: Colors.white, size: 14)
                      : Text('${i + 1}',
                      style: TextStyle(
                          color: isActive
                              ? Colors.white : Colors.grey,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
              ),
              if (i < 2)
                Expanded(
                  child: Container(
                    height: 3,
                    color: isComplete
                        ? AppColors.success
                        : Colors.grey.shade300,
                  ),
                ),
            ],
          ),
        );
      }),
    ),
  );

  // ── Page 1: Basic Info ───────────────────────────────────────────────────
  Widget _buildPage1BasicInfo() => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("Basic Information", "Tell us about your child"),
        const SizedBox(height: 20),

        _label("Child's Name"),
        _textField(
          controller: _nameController,
          hint:       "Enter child's name",
          icon:       Icons.child_care_rounded,
          capitalize: TextCapitalization.words,
        ),
        const SizedBox(height: 20),

        _label("Gender"),
        const SizedBox(height: 10),
        Row(
          children: ['male', 'female'].map((g) {
            final selected = _gender == g;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _gender = g),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: EdgeInsets.only(right: g == 'male' ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary.withOpacity(0.1)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : Colors.grey.shade200,
                      width: selected ? 2 : 1,
                    ),
                    boxShadow: selected ? [] : AppColors.cardShadow,
                  ),
                  child: Column(children: [
                    Text(g == 'male' ? '👦' : '👧',
                        style: const TextStyle(fontSize: 28)),
                    const SizedBox(height: 4),
                    Text(
                      g == 'male' ? 'Boy' : 'Girl',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: selected
                              ? AppColors.primary
                              : AppColors.textSecondary),
                    ),
                  ]),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),

        _label("Age"),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            children: [
              _ageRow(
                label: 'Years',
                value: _ageYears,
                onDecrement: () {
                  if (_ageYears > 1) setState(() => _ageYears--);
                },
                onIncrement: () {
                  if (_ageYears < 5) setState(() => _ageYears++);
                },
              ),
              const SizedBox(height: 12),
              _ageRow(
                label: 'Months',
                value: _ageMonths,
                onDecrement: () {
                  if (_ageMonths > 0) setState(() => _ageMonths--);
                },
                onIncrement: () {
                  if (_ageMonths < 11) setState(() => _ageMonths++);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3E0),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.orange.shade200),
          ),
          child: const Row(children: [
            Text('ℹ️', style: TextStyle(fontSize: 18)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'This app is designed for children aged 1-5 years '
                    'with autism spectrum disorder.',
                style: TextStyle(
                    fontSize: 12, color: Color(0xFFE65100)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),
      ],
    ),
  );

  Widget _ageRow({
    required String label,
    required int value,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
  }) =>
      Row(
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary)),
          ),
          _ageButton(icon: Icons.remove, onTap: onDecrement),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('$value',
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary)),
          ),
          _ageButton(icon: Icons.add, onTap: onIncrement),
        ],
      );

  // ── Page 2: Physical Info ────────────────────────────────────────────────
  Widget _buildPage2PhysicalInfo() => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
            "Physical Details", "We'll calculate nutrition needs"),
        const SizedBox(height: 20),

        _label("Weight (kg)"),
        _textField(
          controller:  _weightController,
          hint:        'e.g. 14.5',
          icon:        Icons.monitor_weight_outlined,
          inputType:   TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(
                RegExp(r'^\d+\.?\d{0,1}'))
          ],
          suffix: 'kg',
        ),
        const SizedBox(height: 20),

        _label("Height (cm)"),
        _textField(
          controller:  _heightController,
          hint:        'e.g. 95',
          icon:        Icons.height_rounded,
          inputType:   TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(
                RegExp(r'^\d+\.?\d{0,1}'))
          ],
          suffix: 'cm',
        ),
        const SizedBox(height: 24),

        if (_weightController.text.isNotEmpty &&
            _heightController.text.isNotEmpty)
          _buildBmiPreview(),

        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppColors.cardGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: AppColors.primaryLight.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('📊 Healthy Range Reference',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      fontSize: 13)),
              const SizedBox(height: 12),
              _refRow('Age 1-2', 'Weight: 9-14 kg',
                  'Height: 75-90 cm'),
              _refRow('Age 3-4', 'Weight: 12-18 kg',
                  'Height: 90-107 cm'),
              _refRow('Age 5', 'Weight: 16-22 kg',
                  'Height: 107-116 cm'),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    ),
  );

  Widget _buildBmiPreview() {
    try {
      final weight = double.parse(_weightController.text);
      final height = double.parse(_heightController.text);
      final bmi    = weight / ((height / 100) * (height / 100));
      String category, color, emoji;
      if (bmi < 14.0) {
        category = 'Underweight'; color = '🟡'; emoji = '⚠️';
      } else if (bmi < 17.0) {
        category = 'Normal'; color = '🟢'; emoji = '✅';
      } else {
        category = 'Overweight'; color = '🟡'; emoji = '⚠️';
      }
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BMI: ${bmi.toStringAsFixed(1)} $color',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
                Text('Status: $category',
                    style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13)),
              ]),
        ]),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }

  Widget _refRow(String age, String weight, String height) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      SizedBox(
          width: 56,
          child: Text(age,
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: AppColors.textSecondary))),
      const SizedBox(width: 4),
      Flexible(
        child: Text(weight,
            style: const TextStyle(
                fontSize: 12, color: AppColors.textPrimary),
            overflow: TextOverflow.ellipsis),
      ),
      const SizedBox(width: 4),
      Flexible(
        child: Text('| $height',
            style: const TextStyle(
                fontSize: 12, color: AppColors.textPrimary),
            overflow: TextOverflow.ellipsis),
      ),
    ]),
  );

  // ── Page 3: Dietary Info ─────────────────────────────────────────────────
  Widget _buildPage3DietaryInfo() => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("Food Preferences", "Help us avoid allergens"),
        const SizedBox(height: 20),

        _label("Allergies (select all that apply)"),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: _allergyOptions.map((allergy) {
            final selected = _selectedAllergies.contains(allergy);
            return GestureDetector(
              onTap: () => setState(() {
                selected
                    ? _selectedAllergies.remove(allergy)
                    : _selectedAllergies.add(allergy);
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.error.withOpacity(0.1)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? AppColors.error : Colors.grey.shade200,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Text(
                  (selected ? '❌ ' : '') + allergy,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppColors.error
                          : AppColors.textSecondary),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),

        _label("Dietary Restrictions"),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: _restrictionOptions.map((restriction) {
            final selected =
            _selectedRestrictions.contains(restriction);
            return GestureDetector(
              onTap: () => setState(() {
                selected
                    ? _selectedRestrictions.remove(restriction)
                    : _selectedRestrictions.add(restriction);
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.secondary.withOpacity(0.1)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? AppColors.secondary
                        : Colors.grey.shade200,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Text(
                  (selected ? '✅ ' : '') + restriction,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppColors.secondary
                          : AppColors.textSecondary),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('🎯 What happens next?',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      fontFamily: 'Nunito')),
              const SizedBox(height: 10),
              _nextStepItem('Personalized meal plan generated'),
              _nextStepItem('Allergens automatically excluded'),
              _nextStepItem(
                  "Calories & protein adjusted to child's BMI"),
              _nextStepItem('Missed meals tracked & rescheduled'),
              _nextStepItem('Daily reminders for meals & meds'),
              _nextStepItem(
                  'Food auto-updates when profile changes ✅'),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    ),
  );

  Widget _nextStepItem(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(children: [
      const Icon(Icons.check_circle_outline,
          color: Colors.white, size: 16),
      const SizedBox(width: 8),
      Flexible(
        child: Text(text,
            style: const TextStyle(
                color: Colors.white, fontSize: 13)),
      ),
    ]),
  );

  Widget _buildBottomButtons() => Padding(
    padding: const EdgeInsets.all(20),
    child: Row(children: [
      if (_currentPage > 0)
        Expanded(
          child: OutlinedButton(
            onPressed: () {
              _pageController.previousPage(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeInOut);
              setState(() => _currentPage--);
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text('Back',
                style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700)),
          ),
        ),
      if (_currentPage > 0) const SizedBox(width: 12),
      Expanded(
        flex: 2,
        child: Consumer<ChildProvider>(
          builder: (_, cp, __) => ElevatedButton(
            onPressed: cp.isLoading ? null : _nextPage,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: cp.isLoading
                ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
                : Text(
                _currentPage == 2
                    ? '🚀 Create Meal Plan'
                    : 'Next →',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15)),
          ),
        ),
      ),
    ]),
  );

  Widget _sectionTitle(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title,
          style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              fontFamily: 'Nunito')),
      const SizedBox(height: 4),
      Text(subtitle,
          style: const TextStyle(
              fontSize: 13, color: AppColors.textSecondary)),
    ],
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text,
        style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: AppColors.textPrimary)),
  );

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType inputType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization capitalize = TextCapitalization.none,
    String? suffix,
  }) =>
      TextField(
        controller:         controller,
        keyboardType:       inputType,
        inputFormatters:    inputFormatters,
        textCapitalization: capitalize,
        onChanged:          (_) => setState(() {}),
        decoration: InputDecoration(
          hintText:    hint,
          prefixIcon:  Icon(icon, color: AppColors.primary),
          suffixText:  suffix,
          suffixStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary),
          filled:      true,
          fillColor:   Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.shade200)),
          focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
              borderSide:
              BorderSide(color: AppColors.primary, width: 2)),
        ),
      );

  Widget _ageButton(
      {required IconData icon, required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
      );
}