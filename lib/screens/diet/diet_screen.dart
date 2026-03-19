import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../models/meal_model.dart';
import '../../providers/diet_provider.dart';
import '../../providers/child_provider.dart';
import 'meal_detail_screen.dart';

class DietScreen extends StatefulWidget {
  const DietScreen({super.key});

  @override
  State<DietScreen> createState() => _DietScreenState();
}

class _DietScreenState extends State<DietScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _tabs = ['Today', 'Weekly', 'Missed', 'Recommended'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final child = context.read<ChildProvider>().child;
      if (child != null) {
        // ✅ FIXED: regenerateMealsForChild loads new Indian autism food menu
        context.read<DietProvider>().regenerateMealsForChild(child);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            backgroundColor: AppColors.secondary,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded,
                  color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: _buildHeader(),
            ),
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              tabs: _tabs.map((t) => Tab(text: t)).toList(),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _TodayTab(),
            _WeeklyTab(),
            _MissedTab(),
            _RecommendedTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() => Consumer2<DietProvider, ChildProvider>(
    builder: (_, diet, child, __) => Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4CAF87), Color(0xFF7EC8A4)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 52),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('🥗', style: TextStyle(fontSize: 28)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Meal Plan',
                      style: TextStyle(
                          color: Colors.white, fontSize: 20,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Nunito')),
                  if (child.child != null)
                    Text(
                      '${child.child!.name} • '
                          '${child.child!.ageDisplay} • '
                          '${child.child!.adjustedCalorieNeeds} cal/day',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Stack(alignment: Alignment.center, children: [
              SizedBox(
                width: 50, height: 50,
                child: CircularProgressIndicator(
                  value:       diet.progressToday,
                  strokeWidth: 5,
                  backgroundColor: Colors.white30,
                  valueColor:
                  const AlwaysStoppedAnimation(Colors.white),
                ),
              ),
              Text(
                '${diet.completedToday}/${diet.totalToday}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700),
              ),
            ]),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 6, children: [
            _statChip('🔥 ${diet.consumedCalories} cal consumed'),
            _statChip('❌ ${diet.missedMeals.length} missed'),
          ]),
        ],
      ),
    ),
  );

  Widget _statChip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.2),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text,
        style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600)),
  );
}

// ── Today Tab ──────────────────────────────────────────────────────────────
class _TodayTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer2<DietProvider, ChildProvider>(
      builder: (_, diet, childProv, __) {
        if (diet.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (diet.todayMeals.isEmpty) {
          return _EmptyState(
            emoji:    '🥗',
            title:    'No Meal Plan Yet',
            subtitle: "Set up your child's profile to generate a "
                'personalized meal plan',
          );
        }

        final categories = {
          'morning_milk':  '🌅 Morning Milk',
          'breakfast':     '☀️ Breakfast',
          'snack':         '🍎 Morning Snack',
          'lunch':         '🌞 Lunch',
          'evening_snack': '🌤️ Evening Snack',
          'dinner':        '🌙 Dinner',
          'bedtime_milk':  '🌛 Bedtime Milk',
        };

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _NutritionSummaryCard(diet: diet),
            const SizedBox(height: 16),

            ...categories.entries.map((entry) {
              final meals = diet.todayMeals
                  .where((m) => m.category == entry.key)
                  .toList();
              if (meals.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(entry.value,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.textSecondary)),
                  ),
                  ...meals.map((meal) {
                    final index = diet.todayMeals.indexOf(meal);
                    return _MealCard(
                      meal:  meal,
                      index: index,
                      onComplete: () => diet.markMealCompleted(index),
                      onMiss: () {
                        final child = childProv.child;
                        if (child != null) {
                          diet.markMealMissed(index, child);
                        }
                      },
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MealDetailScreen(meal: meal),
                        ),
                      ),
                    );
                  }),
                ],
              );
            }),
            const SizedBox(height: 80),
          ],
        );
      },
    );
  }
}

// ── Weekly Tab ─────────────────────────────────────────────────────────────
class _WeeklyTab extends StatefulWidget {
  @override
  State<_WeeklyTab> createState() => _WeeklyTabState();
}

class _WeeklyTabState extends State<_WeeklyTab> {
  int _selectedDay = DateTime.now().weekday - 1;
  final _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    return Consumer<DietProvider>(
      builder: (_, diet, __) {
        final dayMeals = diet.weeklyPlan[_days[_selectedDay]] ?? [];
        return Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding:
                const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: List.generate(_days.length, (i) {
                    final selected = i == _selectedDay;
                    final date     = DateTime.now().subtract(Duration(
                        days: DateTime.now().weekday - 1 - i));
                    return GestureDetector(
                      onTap: () =>
                          setState(() => _selectedDay = i),
                      child: AnimatedContainer(
                        duration:
                        const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.secondary
                              : Colors.grey.shade100,
                          borderRadius:
                          BorderRadius.circular(12),
                        ),
                        child: Column(children: [
                          Text(_days[i],
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textSecondary)),
                          const SizedBox(height: 2),
                          Text('${date.day}',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textPrimary)),
                        ]),
                      ),
                    );
                  }),
                ),
              ),
            ),

            Expanded(
              child: dayMeals.isEmpty
                  ? _EmptyState(
                  emoji:    '📅',
                  title:    'No meals planned',
                  subtitle: 'Set up your child profile to generate '
                      'weekly plan')
                  : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: dayMeals.length,
                itemBuilder: (_, i) => _MealCard(
                  meal:       dayMeals[i],
                  index:      i,
                  isWeekly:   true,
                  onComplete: () {},
                  onMiss:     () {},
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            MealDetailScreen(meal: dayMeals[i])),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ── Missed Tab ─────────────────────────────────────────────────────────────
class _MissedTab extends StatefulWidget {
  @override
  State<_MissedTab> createState() => _MissedTabState();
}

class _MissedTabState extends State<_MissedTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<DietProvider>().refreshMissed();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DietProvider>(
      builder: (_, diet, __) {
        if (diet.missedMeals.isEmpty) {
          return _EmptyState(
            emoji:    '🎉',
            title:    'No Missed Meals!',
            subtitle: 'Great job! All meals are on track today.',
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.error.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Text('⚠️', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${diet.missedMeals.length} meal(s) missed today. '
                        'They will be recommended next week!',
                    style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ]),
            ),
            ...diet.missedMeals.map((meal) => _MealCard(
              meal:       meal,
              index:      0,
              isMissed:   true,
              onComplete: () {
                final index = diet.todayMeals.indexOf(meal);
                if (index != -1) diet.markMealCompleted(index);
              },
              onMiss: () {},
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          MealDetailScreen(meal: meal))),
            )),
          ],
        );
      },
    );
  }
}

// ── Recommended Tab ────────────────────────────────────────────────────────
class _RecommendedTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<DietProvider>(
      builder: (_, diet, __) {
        if (diet.recommendedMeals.isEmpty) {
          return _EmptyState(
            emoji:    '⭐',
            title:    'No Recommendations Yet',
            subtitle: 'Keep completing meals and check back next week!',
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.primary.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Text('💡', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'These ${diet.recommendedMeals.length} meals are '
                        'recommended next week to make up for missed '
                        'nutrition.',
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ]),
            ),
            ...diet.recommendedMeals.map((meal) => _MealCard(
              meal:          meal,
              index:         0,
              isRecommended: true,
              onComplete:    () {},
              onMiss:        () {},
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          MealDetailScreen(meal: meal))),
            )),
          ],
        );
      },
    );
  }
}

// ── Meal Card Widget ──────────────────────────────────────────────────────
class _MealCard extends StatelessWidget {
  final MealModel    meal;
  final int          index;
  final bool         isWeekly;
  final bool         isMissed;
  final bool         isRecommended;
  final VoidCallback onComplete;
  final VoidCallback onMiss;
  final VoidCallback onTap;

  const _MealCard({
    required this.meal,
    required this.index,
    required this.onComplete,
    required this.onMiss,
    required this.onTap,
    this.isWeekly      = false,
    this.isMissed      = false,
    this.isRecommended = false,
  });

  Color get _cardColor {
    if (meal.isCompleted) return AppColors.success.withOpacity(0.05);
    if (meal.isMissed)    return AppColors.error.withOpacity(0.05);
    if (isRecommended)    return AppColors.primary.withOpacity(0.05);
    return Colors.white;
  }

  Color get _borderColor {
    if (meal.isCompleted) return AppColors.success.withOpacity(0.4);
    if (meal.isMissed)    return AppColors.error.withOpacity(0.4);
    if (isRecommended)    return AppColors.primary.withOpacity(0.4);
    return Colors.grey.shade200;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color:        _cardColor,
          borderRadius: BorderRadius.circular(16),
          border:       Border.all(color: _borderColor),
          boxShadow:    AppColors.cardShadow,
        ),
        child: Row(children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color:        AppColors.secondary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(child: Text(meal.emoji,
                style: const TextStyle(fontSize: 26))),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(meal.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppColors.textPrimary),
                        overflow: TextOverflow.ellipsis),
                  ),
                  if (meal.isCompleted)
                    const Icon(Icons.check_circle_rounded,
                        color: AppColors.success, size: 20),
                  if (meal.isMissed && !meal.isCompleted)
                    const Icon(Icons.cancel_rounded,
                        color: AppColors.error, size: 20),
                  if (isRecommended)
                    const Icon(Icons.star_rounded,
                        color: AppColors.primary, size: 20),
                ]),
                const SizedBox(height: 4),
                Wrap(spacing: 8, runSpacing: 2, children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.access_time_rounded,
                        size: 12, color: AppColors.textHint),
                    const SizedBox(width: 4),
                    Text(meal.time,
                        style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textHint)),
                  ]),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(
                        Icons.local_fire_department_rounded,
                        size: 12, color: AppColors.accent),
                    const SizedBox(width: 4),
                    Text('${meal.calories} cal',
                        style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.accent,
                            fontWeight: FontWeight.w600)),
                  ]),
                ]),
                if (meal.nutrients.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4, runSpacing: 4,
                    children: meal.nutrients.take(3).map((n) =>
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.secondary
                                .withOpacity(0.15),
                            borderRadius:
                            BorderRadius.circular(6),
                          ),
                          child: Text(n,
                              style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.secondary,
                                  fontWeight: FontWeight.w600)),
                        )).toList(),
                  ),
                ],
              ],
            ),
          ),

          if (!isWeekly && !meal.isCompleted && !isRecommended)
            Column(mainAxisSize: MainAxisSize.min, children: [
              GestureDetector(
                onTap: onComplete,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: AppColors.success, size: 18),
                ),
              ),
              const SizedBox(height: 6),
              if (!meal.isMissed)
                GestureDetector(
                  onTap: onMiss,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.close_rounded,
                        color: AppColors.error, size: 18),
                  ),
                ),
            ]),

          if (isMissed && meal.isMissed)
            GestureDetector(
              onTap: onComplete,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('Mark Done',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ),
        ]),
      ).animate()
          .fadeIn(delay: Duration(milliseconds: index * 50))
          .slideX(begin: 0.05),
    );
  }
}

// ── Nutrition Summary Card ─────────────────────────────────────────────────
class _NutritionSummaryCard extends StatelessWidget {
  final DietProvider diet;
  const _NutritionSummaryCard({required this.diet});

  @override
  Widget build(BuildContext context) {
    final child   = context.read<ChildProvider>().child;
    final target  = child?.adjustedCalorieNeeds ?? 1200;
    final percent =
    (diet.consumedCalories / target).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4CAF87), Color(0xFF7EC8A4)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('⚡ Daily Nutrition',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14)),
            const Spacer(),
            Text('${diet.consumedCalories} / $target cal',
                style: const TextStyle(
                    color: Colors.white70, fontSize: 12)),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value:           percent,
              minHeight:       8,
              backgroundColor: Colors.white30,
              valueColor:
              const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _nutritionStat('Completed',
                  '${diet.completedToday}/${diet.totalToday}', '🍽️'),
              _nutritionStat(
                  'Missed', '${diet.missedMeals.length}', '❌'),
              _nutritionStat(
                  'Remaining',
                  '${diet.totalToday - diet.completedToday}',
                  '⏳'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _nutritionStat(
      String label, String value, String emoji) =>
      Column(children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15)),
        Text(label,
            style: const TextStyle(
                color: Colors.white70, fontSize: 11)),
      ]);
}

// ── Empty State ────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final String emoji, title, subtitle;
  const _EmptyState(
      {required this.emoji,
        required this.title,
        required this.subtitle});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13)),
        ],
      ),
    ),
  );
}