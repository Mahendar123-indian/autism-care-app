import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/child_provider.dart';
import '../../providers/diet_provider.dart';
import '../../providers/medication_provider.dart';
import '../medication/ai_suggestions_screen.dart';
import '../medication/refill_tracker_screen.dart';
import '../medication/medication_history_screen.dart';
import '../settings/settings_screen.dart';
import '../../widgets/alarm_setup_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _drawerController;
  late AnimationController _pulseController;

  static const List<String> _tips = [
    'Omega-3 fatty acids in salmon and walnuts support brain function and may reduce behavioral challenges in autism.',
    'Fermented foods like idli and curd provide probiotics that improve the gut-brain axis, reducing behavioral symptoms.',
    'Consistent meal times every day significantly reduce mealtime anxiety. Try to keep within 15 minutes.',
    'Magnesium from banana and almonds activates GABA receptors, reducing hyperactivity and improving sleep.',
    'Turmeric curcumin has neuroprotective properties. Studies show reduced autism severity with daily use.',
    'Iron deficiency affects dopamine synthesis — a key neurotransmitter dysregulated in autism.',
    'Zinc from sesame seeds and lentils supports immune function and reduces inflammation in autistic children.',
  ];

  String get _todayTip => _tips[DateTime.now().day % _tips.length];

  @override
  void initState() {
    super.initState();
    _drawerController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _pulseController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _drawerController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _loadData() {
    final child = context.read<ChildProvider>().child;
    if (child != null) {
      context.read<DietProvider>().regenerateMealsForChild(child);
      context.read<MedicationProvider>().loadMedications(childId: child.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer4<AuthProvider, ChildProvider, DietProvider,
        MedicationProvider>(
      builder: (context, auth, childProv, diet, med, _) {
        final user  = auth.user;
        final child = childProv.child;

        return Scaffold(
          backgroundColor: AppColors.background,
          drawer: _buildDrawer(context, auth, child),
          body: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ── AppBar ───────────────────────────────────────────────────
              SliverAppBar(
                expandedHeight: 220,
                floating: false,
                pinned:   true,
                backgroundColor: AppColors.primary,
                elevation: 0,
                leading: Builder(builder: (ctx) => IconButton(
                  icon: const Icon(Icons.menu_rounded,
                      color: Colors.white, size: 26),
                  onPressed: () => Scaffold.of(ctx).openDrawer(),
                )),
                actions: [
                  Consumer<MedicationProvider>(builder: (_, m, __) => Container(
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Text('🔥', style: TextStyle(fontSize: 14)),
                      const SizedBox(width: 4),
                      Text('${m.currentStreak}d',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12)),
                    ]),
                  )),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.notifications_none_rounded,
                        color: Colors.white),
                    onPressed: () {},
                  ),
                  GestureDetector(
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.profile),
                    child: Container(
                      margin: const EdgeInsets.only(right: 16),
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.25),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Center(child: Text(
                        user?.name.isNotEmpty == true
                            ? user!.name[0].toUpperCase() : '👤',
                        style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.w800),
                      )),
                    ),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: _buildHeaderBg(user, child, diet, med),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── UPGRADED Today's Progress Card ────────────────
                        _buildProgressCard(diet, med, child?.adjustedCalorieNeeds ?? 1200)
                            .animate().fadeIn().slideY(begin: 0.1),
                        const SizedBox(height: 20),

// ✅ Shows alarm setup card for all phone brands — disappears after done
                        const AlarmSetupCard(),

                        _buildSectionHeader(context, 'Quick Actions', null),
                        const SizedBox(height: 12),
                        _buildQuickActions(context)
                            .animate().fadeIn(delay: 100.ms),
                        const SizedBox(height: 20),

                        if (med.needsRefillList.isNotEmpty ||
                            med.missedMedicationsToday.isNotEmpty)
                          _buildAlertsSection(med)
                              .animate().fadeIn(delay: 120.ms),

                        _buildSectionHeader(context, "Today's Meals",
                                () => Navigator.pushNamed(
                                context, AppRoutes.diet)),
                        const SizedBox(height: 12),
                        _buildTodayMeals(context, diet)
                            .animate().fadeIn(delay: 200.ms),
                        const SizedBox(height: 20),

                        _buildMedicationCard(context, med)
                            .animate().fadeIn(delay: 300.ms),
                        const SizedBox(height: 20),

                        _buildMoodCheckin(context)
                            .animate().fadeIn(delay: 350.ms),
                        const SizedBox(height: 20),

                        if (child != null)
                          _buildChildStats(child)
                              .animate().fadeIn(delay: 400.ms),
                        if (child != null) const SizedBox(height: 20),

                        _buildAdherenceMini(med)
                            .animate().fadeIn(delay: 420.ms),
                        const SizedBox(height: 20),

                        _buildDailyTip()
                            .animate().fadeIn(delay: 450.ms),
                        const SizedBox(height: 80),
                      ]),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(context),
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ── UPGRADED TODAY'S PROGRESS CARD (Protein replaces Calories) ──────────
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildProgressCard(DietProvider diet, MedicationProvider med, int targetCal) {
    // Dynamic protein values from DietProvider
    final consumedProtein = diet.consumedProteinToday;
    final proteinTarget   = diet.proteinTarget;
    final proteinProgress = diet.proteinProgress; // already clamped 0.0–1.0

    final nutritionProgress  = diet.progressToday.clamp(0.0, 1.0);
    final medicationProgress = med.progressToday.clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header row ──────────────────────────────────────────────────
          Row(children: [
            const Expanded(
              child: Text("Today's Progress",
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      fontFamily: 'Nunito')),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${DateTime.now().day}/${DateTime.now().month}',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 11,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ]),

          const SizedBox(height: 18),

          // ── Three circular progress indicators ───────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Nutrition
              _CircularProgressTile(
                label:    'Nutrition',
                emoji:    '🥗',
                progress: nutritionProgress,
                value:    '${(nutritionProgress * 100).round()}%',
                color:    const Color(0xFF4ADE80),
                bgColor:  const Color(0xFF4ADE80),
              ),

              // ── PROTEIN (replaces Calories) ──────────────────────────────
              _CircularProgressTile(
                label:    'Protein',
                emoji:    '🥩',
                progress: proteinProgress,
                // Show actual grams consumed vs target
                value:    '${consumedProtein.toStringAsFixed(0)}g',
                subValue: '/${proteinTarget.toStringAsFixed(0)}g',
                color:    const Color(0xFFFBBF24),
                bgColor:  const Color(0xFFFBBF24),
                isHighlighted: true,
              ),

              // Medication
              _CircularProgressTile(
                label:    'Medication',
                emoji:    '💊',
                progress: medicationProgress,
                value:    '${(medicationProgress * 100).round()}%',
                color:    const Color(0xFFFF8C69),
                bgColor:  const Color(0xFFFF8C69),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // ── Protein detail bar ───────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.15)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🥩', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text('Protein Intake',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12)),
                  ),
                  // Dynamic consumed / target display
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '${consumedProtein.toStringAsFixed(1)}g',
                          style: const TextStyle(
                              color: Color(0xFFFBBF24),
                              fontWeight: FontWeight.w800,
                              fontSize: 13),
                        ),
                        TextSpan(
                          text: ' / ${proteinTarget.toStringAsFixed(0)}g',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                // Segmented protein progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Stack(
                    children: [
                      // Background
                      Container(
                        height: 10,
                        color: Colors.white.withOpacity(0.15),
                      ),
                      // Fill
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        height: 10,
                        width: (MediaQuery.of(context).size.width - 88) *
                            proteinProgress,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                // Milestone markers
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _proteinMilestone('25%', proteinProgress >= 0.25),
                    _proteinMilestone('50%', proteinProgress >= 0.50),
                    _proteinMilestone('75%', proteinProgress >= 0.75),
                    _proteinMilestone('100%', proteinProgress >= 1.0),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ── Bottom quick stats row ───────────────────────────────────────
          Row(
            children: [
              _miniStat('🍽️', '${diet.completedToday}/${diet.totalToday}', 'Meals'),
              _miniDivider(),
              _miniStat('❌', '${diet.missedMeals.length}', 'Missed'),
              _miniDivider(),
              _miniStat('💊', '${med.takenToday}/${med.totalToday}', 'Meds'),
              _miniDivider(),
              _miniStat('⏳', '${diet.totalToday - diet.completedToday}', 'Left'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _proteinMilestone(String label, bool reached) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 6, height: 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: reached
              ? const Color(0xFFFBBF24)
              : Colors.white.withOpacity(0.3),
        ),
      ),
      const SizedBox(height: 2),
      Text(label,
          style: TextStyle(
              fontSize: 8,
              color: reached
                  ? const Color(0xFFFBBF24)
                  : Colors.white.withOpacity(0.4),
              fontWeight: reached ? FontWeight.w700 : FontWeight.normal)),
    ],
  );

  Widget _miniStat(String emoji, String value, String label) => Expanded(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(emoji, style: const TextStyle(fontSize: 14)),
      const SizedBox(height: 2),
      Text(value,
          style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12)),
      Text(label,
          style: TextStyle(
              color: Colors.white.withOpacity(0.55),
              fontSize: 9)),
    ]),
  );

  Widget _miniDivider() => Container(
    width: 1, height: 28,
    color: Colors.white.withOpacity(0.15),
  );

  // ── Drawer ────────────────────────────────────────────────────────────────
  Widget _buildDrawer(
      BuildContext context, AuthProvider auth, dynamic child) {
    final user = auth.user;
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration:
            const BoxDecoration(gradient: AppColors.primaryGradient),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.25),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Center(child: Text(
                        user?.name.isNotEmpty == true
                            ? user!.name[0].toUpperCase() : '👤',
                        style: const TextStyle(
                            fontSize: 24,
                            color: Colors.white,
                            fontWeight: FontWeight.w800),
                      )),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user?.name ?? 'Care Giver',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Nunito'),
                              overflow: TextOverflow.ellipsis),
                          Text(user?.email ?? '',
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.75),
                                  fontSize: 12),
                              overflow: TextOverflow.ellipsis),
                        ])),
                  ]),
                  if (child != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Text('👶', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 6),
                        Text('${child.name} · ${child.ageYears}y',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ],
                ]),
          ),

          Expanded(child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _drawerSection('Main'),
                _drawerTile(context, '🏠', 'Home',
                        () { Navigator.pop(context); }),
                _drawerTile(context, '🥗', 'Meal Plan', () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.diet);
                }),
                _drawerTile(context, '💊', 'Medications', () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.medication);
                }),
                _drawerTile(context, '😊', 'Mood Tracker', () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.moodTrack);
                }),
                _drawerTile(context, '📊', 'Progress', () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.progress);
                }),

                _drawerSection('Settings & More'),
                _drawerTile(context, '⚙️', 'Settings', () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const SettingsScreen()));
                }),
                _drawerTile(context, '👤', 'Profile', () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.profile);
                }),
                _drawerTile(context, '👶', 'Child Profile', () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.childSetup);
                }),
                _drawerTile(context, 'ℹ️', 'About AutiCare', () {
                  Navigator.pop(context);
                  _showAboutDialog(context);
                }),

                const Divider(height: 20),
                _drawerTile(context, '🚪', 'Sign Out', () async {
                  Navigator.pop(context);
                  await context.read<AuthProvider>().signOut();
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                        context, AppRoutes.login, (_) => false);
                  }
                }, color: AppColors.error),
              ])),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
                'AutiCare v1.0.0 — Autism Care & Dietary Management',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 10, color: AppColors.textHint)),
          ),
        ]),
      ),
    );
  }

  Widget _drawerSection(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Text(title,
        style: const TextStyle(
            fontSize: 11, fontWeight: FontWeight.w700,
            color: AppColors.textHint, letterSpacing: 1.2)),
  );

  Widget _drawerTile(BuildContext context, String emoji, String title,
      VoidCallback onTap, {Color? color}) =>
      ListTile(
        leading: Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: (color ?? AppColors.primary).withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 18))),
        ),
        title: Text(title,
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600,
                color: color ?? AppColors.textPrimary)),
        onTap: onTap,
        dense: true,
        horizontalTitleGap: 10,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      );

  void _showAboutDialog(BuildContext context) => showDialog(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
      title: const Row(children: [
        Text('💙', style: TextStyle(fontSize: 24)),
        SizedBox(width: 8),
        Text('About AutiCare',
            style: TextStyle(
                fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
      ]),
      content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'AutiCare is an AI-powered autism care and dietary '
                    'management app designed to help parents and '
                    'caregivers of autistic children.',
                style: TextStyle(fontSize: 13, height: 1.5)),
            SizedBox(height: 12),
            Text('Version: 1.0.0',
                style: TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
            Text('Built with ❤️ for autism families',
                style: TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
          ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'))
      ],
    ),
  );

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeaderBg(dynamic user, dynamic child, DietProvider diet,
      MedicationProvider med) =>
      Container(
        decoration:
        const BoxDecoration(gradient: AppColors.primaryGradient),
        padding: const EdgeInsets.fromLTRB(20, 70, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_getGreeting(),
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.8), fontSize: 13)),
              const SizedBox(height: 2),
              Text(user?.name ?? 'Care Giver',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 22,
                      fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
              if (child != null) ...[
                const SizedBox(height: 2),
                Text(
                    '${child.name} · ${child.ageYears}y '
                        '${child.ageMonthsRemainder}m',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12)),
              ],
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 6, children: [
                _statChip(
                    '${diet.completedToday}/${diet.totalToday} Meals',
                    '🥗'),
                _statChip(
                    '${med.takenToday}/${med.totalToday} Meds', '💊'),
                _statChip('${diet.consumedCalories} cal', '⚡'),
                _statChip(
                    '${(med.overallWeeklyAdherence * 100).round()}% adherence',
                    '📈'),
              ]),
            ]),
      );

  Widget _statChip(String label, String icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(icon, style: const TextStyle(fontSize: 11)),
      const SizedBox(width: 4),
      Text(label,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600)),
    ]),
  );

  // ── Quick Actions ─────────────────────────────────────────────────────────
  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      {'label': 'Meal Plan',   'emoji': '🥗', 'color': AppColors.secondary,    'bg': const Color(0xFFEEFAF4)},
      {'label': 'Medications', 'emoji': '💊', 'color': AppColors.primary,       'bg': const Color(0xFFEEF4FF)},
      {'label': 'Mood Log',    'emoji': '😊', 'color': AppColors.accent,        'bg': const Color(0xFFFFF3EE)},
      {'label': 'Progress',    'emoji': '📊', 'color': const Color(0xFF9B8DEF), 'bg': const Color(0xFFF3EEFF)},
      {'label': 'AI Tips',     'emoji': '🤖', 'color': const Color(0xFF6C63FF), 'bg': const Color(0xFFF0EEFF)},
      {'label': 'Refill',      'emoji': '🔄', 'color': const Color(0xFF4CAF50), 'bg': const Color(0xFFEEFAF0)},
      {'label': 'History',     'emoji': '📅', 'color': const Color(0xFF9C27B0), 'bg': const Color(0xFFF8EEF8)},
      {'label': 'Settings',    'emoji': '⚙️', 'color': const Color(0xFF607D8B), 'bg': const Color(0xFFEEF2F5)},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.82),
      itemCount: actions.length,
      itemBuilder: (_, i) {
        final a = actions[i];
        return GestureDetector(
          onTap: () => _handleQuickAction(context, i),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 54, height: 54,
              decoration: BoxDecoration(
                color: a['bg'] as Color,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(
                    color: (a['color'] as Color).withOpacity(0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 3))],
              ),
              child: Center(child: Text(a['emoji'] as String,
                  style: const TextStyle(fontSize: 24))),
            ),
            const SizedBox(height: 5),
            Text(a['label'] as String,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary)),
          ]),
        );
      },
    );
  }

  void _handleQuickAction(BuildContext context, int index) {
    switch (index) {
      case 0: Navigator.pushNamed(context, AppRoutes.diet); break;
      case 1: Navigator.pushNamed(context, AppRoutes.medication); break;
      case 2: Navigator.pushNamed(context, AppRoutes.moodTrack); break;
      case 3: Navigator.pushNamed(context, AppRoutes.progress); break;
      case 4: Navigator.push(context, MaterialPageRoute(
          builder: (_) => const AISuggestionsScreen())); break;
      case 5: Navigator.push(context, MaterialPageRoute(
          builder: (_) => const RefillTrackerScreen())); break;
      case 6: Navigator.push(context, MaterialPageRoute(
          builder: (_) => const MedicationHistoryScreen())); break;
      case 7: Navigator.push(context, MaterialPageRoute(
          builder: (_) => const SettingsScreen())); break;
    }
  }

  // ── Alerts ────────────────────────────────────────────────────────────────
  Widget _buildAlertsSection(MedicationProvider med) => Column(children: [
    if (med.needsRefillList.isNotEmpty)
      _alertCard('🔴',
          '${med.needsRefillList.map((m) => m.name).join(', ')} '
              'need${med.needsRefillList.length == 1 ? 's' : ''} refill!',
          AppColors.warning).animate().fadeIn().shake(hz: 2),
    if (med.missedMedicationsToday.isNotEmpty)
      _alertCard('⚠️',
          '${med.missedMedicationsToday.length} medication(s) missed today!',
          AppColors.error).animate().fadeIn(),
    const SizedBox(height: 16),
  ]);

  Widget _alertCard(String icon, String msg, Color color) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withOpacity(0.3)),
    ),
    child: Row(children: [
      Text(icon, style: const TextStyle(fontSize: 18)),
      const SizedBox(width: 10),
      Expanded(child: Text(msg,
          style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600))),
    ]),
  );

  // ── Today's Meals ─────────────────────────────────────────────────────────
  Widget _buildTodayMeals(BuildContext context, DietProvider diet) {
    if (diet.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (diet.todayMeals.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppColors.cardShadow),
        child: const Center(child: Text(
            'No meals planned yet.\nSetup child profile to generate meals.',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: AppColors.textSecondary, fontSize: 13))),
      );
    }
    return Column(
        children: diet.todayMeals.take(3).map((meal) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppColors.cardShadow,
            border: meal.isCompleted
                ? Border.all(color: AppColors.success.withOpacity(0.3))
                : meal.isMissed
                ? Border.all(color: AppColors.error.withOpacity(0.3))
                : null,
          ),
          child: Row(children: [
            Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12)),
                child: Center(child: Text(meal.emoji,
                    style: const TextStyle(fontSize: 20)))),
            const SizedBox(width: 12),
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text(meal.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary))),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 70),
                      child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(6)),
                          child: Text(meal.time,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600))),
                    ),
                  ]),
                  Text('${meal.calories} cal · ${meal.category}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary)),
                ])),
            const SizedBox(width: 8),
            Icon(
                meal.isCompleted
                    ? Icons.check_circle_rounded
                    : meal.isMissed
                    ? Icons.cancel_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: meal.isCompleted
                    ? AppColors.success
                    : meal.isMissed
                    ? AppColors.error
                    : Colors.grey.shade300,
                size: 22),
          ]),
        )).toList());
  }

  // ── Medication Card ───────────────────────────────────────────────────────
  Widget _buildMedicationCard(
      BuildContext context, MedicationProvider med) =>
      GestureDetector(
        onTap: () => Navigator.pushNamed(context, AppRoutes.medication),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFFFF8C69), Color(0xFFFFAB91)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(
                color: AppColors.accent.withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 6))],
          ),
          child: Row(children: [
            const Text('💊', style: TextStyle(fontSize: 38)),
            const SizedBox(width: 14),
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Next Medication',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                          fontWeight: FontWeight.w500)),
                  Text(med.nextMedication?.name ?? 'All done today! 🎉',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          fontFamily: 'Nunito')),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.22),
                          borderRadius: BorderRadius.circular(8)),
                      child: Text('⏰ ${med.nextMedicationTime}',
                          style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.22),
                          borderRadius: BorderRadius.circular(8)),
                      child: Text(
                          '${med.takenToday}/${med.totalToday} done',
                          style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ),
                  ]),
                ])),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12)),
              child: const Text('View',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent)),
            ),
          ]),
        ),
      );

  // ── Mood Checkin ──────────────────────────────────────────────────────────
  Widget _buildMoodCheckin(BuildContext context) => GestureDetector(
    onTap: () => Navigator.pushNamed(context, AppRoutes.moodTrack),
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppColors.cardShadow),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(child: Text("How's the mood today? 🌟",
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFamily: 'Nunito'))),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10)),
                child: const Text('Log Now →',
                    style: TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600)),
              ),
            ]),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ['😢', 'Sad'],
                  ['😐', 'Okay'],
                  ['🙂', 'Good'],
                  ['😊', 'Happy'],
                  ['🤩', 'Great'],
                ].map((m) =>
                    Expanded(child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(m[0],
                              style: const TextStyle(fontSize: 26)),
                          const SizedBox(height: 4),
                          Text(m[1],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textHint)),
                        ]))).toList()),
          ]),
    ),
  );

  // ── Child Stats ───────────────────────────────────────────────────────────
  Widget _buildChildStats(dynamic child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppColors.cardShadow),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('👶', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(child: Text('${child.name}\'s Health',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                    fontFamily: 'Nunito'))),
          ]),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _HealthStat('BMI', child.bmi.toStringAsFixed(1), '📊'),
                _HealthStat('Status', child.bmiCategory, '🏃'),
                _HealthStat('Target Cal',
                    '${child.adjustedCalorieNeeds}', '⚡'),
                _HealthStat('Age',
                    '${child.ageYears}y ${child.ageMonthsRemainder}m',
                    '🎂'),
              ]),
        ]),
  );

  // ── Adherence Mini Chart ──────────────────────────────────────────────────
  Widget _buildAdherenceMini(MedicationProvider med) {
    final data = med.last7DaysAdherence;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.cardShadow),
      child: Column(children: [
        Row(children: [
          const Text('📈', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('7-Day Medication Adherence',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    fontFamily: 'Nunito',
                    color: AppColors.textPrimary)),
          ),
          Text('${(med.overallWeeklyAdherence * 100).round()}%',
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppColors.success)),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          height: 50,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: data.map((d) {
              final v = (d['adherence'] as double).clamp(0.0, 1.0);
              final isToday =
                  (d['date'] as DateTime).day == DateTime.now().day;
              return Expanded(child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 600),
                      height: v * 36,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: isToday
                            ? AppColors.accent
                            : v >= 0.8
                            ? AppColors.success
                            : v >= 0.5
                            ? AppColors.warning
                            : AppColors.error,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(d['dayName'] as String,
                        style: TextStyle(
                            fontSize: 9,
                            color: isToday
                                ? AppColors.accent
                                : AppColors.textHint,
                            fontWeight: isToday
                                ? FontWeight.w800
                                : FontWeight.normal)),
                  ]));
            }).toList(),
          ),
        ),
      ]),
    );
  }

  // ── Daily Tip ─────────────────────────────────────────────────────────────
  Widget _buildDailyTip() => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: AppColors.cardGradient,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
          color: AppColors.primaryLight.withOpacity(0.3)),
    ),
    child: Row(children: [
      Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
              color: AppColors.primaryLight.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14)),
          child: const Center(
              child: Text('💡', style: TextStyle(fontSize: 22)))),
      const SizedBox(width: 14),
      Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Autism Tip of the Day',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary)),
            const SizedBox(height: 4),
            Text(_todayTip,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.5)),
          ])),
    ]),
  );

  // ── Bottom Nav ────────────────────────────────────────────────────────────
  Widget _buildBottomNav(BuildContext context) => Container(
    decoration: BoxDecoration(color: Colors.white,
        boxShadow: [BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 20,
            offset: const Offset(0, -4))]),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            ['🏠', 'Home'],
            ['🥗', 'Diet'],
            ['💊', 'Meds'],
            ['📊', 'Progress'],
            ['⚙️', 'Settings'],
          ].asMap().entries.map((entry) {
            final idx      = entry.key;
            final item     = entry.value;
            final selected = _selectedIndex == idx;
            return Expanded(child: GestureDetector(
              onTap: () {
                setState(() => _selectedIndex = idx);
                switch (idx) {
                  case 1:
                    Navigator.pushNamed(context, AppRoutes.diet);
                    break;
                  case 2:
                    Navigator.pushNamed(context, AppRoutes.medication);
                    break;
                  case 3:
                    Navigator.pushNamed(context, AppRoutes.progress);
                    break;
                  case 4:
                    Navigator.push(context, MaterialPageRoute(
                        builder: (_) => const SettingsScreen()));
                    break;
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 4, vertical: 6),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withOpacity(0.08)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(item[0],
                      style:
                      TextStyle(fontSize: selected ? 22 : 20)),
                  const SizedBox(height: 2),
                  Text(item[1],
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? AppColors.primary
                              : AppColors.textHint)),
                ]),
              ),
            ));
          }).toList(),
        ),
      ),
    ),
  );

  Widget _buildSectionHeader(
      BuildContext context, String title, VoidCallback? onTap) =>
      Row(children: [
        Expanded(
          child: Text(title,
              style: Theme.of(context).textTheme.headlineMedium,
              overflow: TextOverflow.ellipsis),
        ),
        if (onTap != null)
          TextButton(
            onPressed: onTap,
            child: const Text('See all →',
                style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
      ]);

  String _getGreeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning ☀️';
    if (h < 17) return 'Good Afternoon 🌤️';
    return 'Good Evening 🌙';
  }
}

// ════════════════════════════════════════════════════════════════════════════
// ── Circular Progress Tile Widget ────────────────────────────────────────────
// ════════════════════════════════════════════════════════════════════════════
class _CircularProgressTile extends StatelessWidget {
  final String  label;
  final String  emoji;
  final double  progress;   // 0.0 – 1.0
  final String  value;      // primary display value
  final String? subValue;   // optional sub-value (e.g. "/22g")
  final Color   color;
  final Color   bgColor;
  final bool    isHighlighted;

  const _CircularProgressTile({
    required this.label,
    required this.emoji,
    required this.progress,
    required this.value,
    required this.color,
    required this.bgColor,
    this.subValue,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            // Outer glow for highlighted (protein)
            if (isHighlighted)
              Container(
                width: 76, height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.3),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            // Background circle
            Container(
              width: 70, height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
            // Custom arc painter
            SizedBox(
              width: 70, height: 70,
              child: CustomPaint(
                painter: _ArcPainter(
                  progress: progress,
                  color: color,
                  bgColor: bgColor.withOpacity(0.2),
                  strokeWidth: isHighlighted ? 6.0 : 5.0,
                ),
              ),
            ),
            // Inner content
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: TextStyle(fontSize: isHighlighted ? 16 : 14)),
                if (subValue != null)
                  RichText(
                    text: TextSpan(children: [
                      TextSpan(
                        text: value,
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w800,
                            fontSize: 11),
                      ),
                      TextSpan(
                        text: subValue,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 8),
                      ),
                    ]),
                  )
                else
                  Text(value,
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 11)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(label,
            style: TextStyle(
                color: isHighlighted ? color : Colors.white70,
                fontSize: 11,
                fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w500)),
      ],
    );
  }
}

// ── Arc Painter for circular progress ────────────────────────────────────────
class _ArcPainter extends CustomPainter {
  final double progress;
  final Color  color;
  final Color  bgColor;
  final double strokeWidth;

  const _ArcPainter({
    required this.progress,
    required this.color,
    required this.bgColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    const startAngle = -math.pi / 2;   // top
    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);

    // Background arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      2 * math.pi,
      false,
      Paint()
        ..color = bgColor
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    if (progress > 0) {
      // Foreground arc with gradient
      final gradientPaint = Paint()
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + sweepAngle,
          colors: [color.withOpacity(0.7), color],
        ).createShader(Rect.fromCircle(center: center, radius: radius))
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        gradientPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.progress != progress || old.color != color;
}

// ── Helper Widgets ────────────────────────────────────────────────────────────
class _HealthStat extends StatelessWidget {
  final String label, value, emoji;
  const _HealthStat(this.label, this.value, this.emoji);

  @override
  Widget build(BuildContext context) =>
      Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 4),
        Text(value,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: AppColors.textPrimary)),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 10, color: AppColors.textSecondary)),
      ]));
}