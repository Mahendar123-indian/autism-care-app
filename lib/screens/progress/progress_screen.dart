import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../constants/app_constants.dart';
import '../../providers/diet_provider.dart';
import '../../providers/medication_provider.dart';
import '../../providers/child_provider.dart';
import '../../services/api_service.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
            expandedHeight:  200,
            pinned:          true,
            backgroundColor: const Color(0xFF9B8DEF),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded,
                  color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: _buildHeader(),
            ),
            bottom: TabBar(
              controller:            _tabController,
              labelColor:            Colors.white,
              unselectedLabelColor:  Colors.white60,
              indicatorColor:        Colors.white,
              indicatorWeight:       3,
              tabs: const [
                Tab(text: 'Nutrition'),
                Tab(text: 'Medication'),
                Tab(text: 'Insights'),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _NutritionProgressTab(),
            _MedicationProgressTab(),
            const _InsightsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() =>
      Consumer3<DietProvider, MedicationProvider, ChildProvider>(
        builder: (_, diet, med, childProv, __) {
          final child  = childProv.child;
          final target = child?.adjustedCalorieNeeds ?? 1200;
          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF7B6FE0), Color(0xFF9B8DEF)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
            ),
            // FIX: Reduced top padding so content fits within expandedHeight=200
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 52),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min, // FIX: don't force column to fill all space
              children: [
                Row(children: [
                  const Text('📊', style: TextStyle(fontSize: 26)),
                  const SizedBox(width: 10),
                  Expanded( // FIX: Expanded prevents child name from overflowing
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Progress Report',
                            style: TextStyle(
                                color:      Colors.white,
                                fontSize:   18,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'Nunito')),
                        if (child != null)
                          Text(child.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                // FIX: Wrap instead of Row so stat chips don't overflow
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _headerStat('🥗', 'Meals',
                        '${diet.completedToday}/${diet.totalToday}'),
                    _headerStat('💊', 'Meds',
                        '${med.takenToday}/${med.totalToday}'),
                    _headerStat('⚡', 'Calories',
                        '${diet.consumedCalories}/$target'),
                  ],
                ),
              ],
            ),
          );
        },
      );

  Widget _headerStat(String emoji, String label, String value) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 6),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value,
              style: const TextStyle(
                  color:      Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize:   13)),
          Text(label,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 11)),
        ]),
      ]);
}

// ════════════════════════════════════════════════════════════════════════════
// NUTRITION PROGRESS TAB
// ════════════════════════════════════════════════════════════════════════════

class _NutritionProgressTab extends StatefulWidget {
  @override
  State<_NutritionProgressTab> createState() => _NutritionProgressTabState();
}

class _NutritionProgressTabState extends State<_NutritionProgressTab> {
  List<double> _weeklyCompleted = [0, 0, 0, 0, 0, 0, 0];
  List<double> _weeklyCalories  = [0, 0, 0, 0, 0, 0, 0];
  bool         _loadingStats    = true;

  final List<String> _weekDays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    _loadWeeklyStats();
  }

  Future<void> _loadWeeklyStats() async {
    try {
      final childId = context.read<ChildProvider>().child?.id;
      if (childId != null && childId.isNotEmpty) {
        final result = await ApiService().getWeeklyProgress(childId);
        if (result['success'] == true && mounted) {
          final data  = result['data'] as Map<String, dynamic>;
          final meals = data['meals'] as Map<String, dynamic>? ?? {};
          setState(() {
            final days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
            for (int i = 0; i < 7; i++) {
              final d = meals[days[i]] as Map<String, dynamic>? ?? {};
              _weeklyCompleted[i] = (d['completed'] as num?)?.toDouble() ?? 0;
              _weeklyCalories[i]  = (d['calories']  as num?)?.toDouble() ?? 0;
            }
            _loadingStats = false;
          });
          return;
        }
      }
    } catch (_) {}
    if (mounted) {
      final diet = context.read<DietProvider>();
      final today = DateTime.now().weekday - 1;
      setState(() {
        _weeklyCompleted[today] = diet.completedToday.toDouble();
        _weeklyCalories[today]  = diet.consumedCalories.toDouble();
        _loadingStats = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<DietProvider, ChildProvider>(
      builder: (_, diet, childProv, __) {
        final child    = childProv.child;
        final target   = child?.adjustedCalorieNeeds ?? 1200;
        final progress = diet.progressToday;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
              title: "Today's Nutrition",
              color: AppColors.secondary,
              items: [
                _SummaryItem('Meals Done',
                    '${diet.completedToday}/${diet.totalToday}', '🍽️'),
                _SummaryItem('Calories',
                    '${diet.consumedCalories}/$target', '⚡'),
                _SummaryItem('Missed',
                    '${diet.missedMeals.length}', '❌'),
                _SummaryItem('Progress',
                    '${(progress * 100).round()}%', '📈'),
              ],
            ).animate().fadeIn(),
            const SizedBox(height: 20),

            if (_loadingStats)
              const Center(child: CircularProgressIndicator())
            else ...[
              _buildChartCard(
                title:    'Weekly Meals Completed',
                subtitle: 'Past 7 days',
                child: _buildBarChart(
                  data:   _weeklyCompleted,
                  labels: _weekDays,
                  color:  AppColors.secondary,
                  maxY:   8,
                ),
              ).animate().fadeIn(delay: 100.ms),
              const SizedBox(height: 16),

              _buildChartCard(
                title:    'Weekly Calorie Intake',
                subtitle: 'Target: $target cal/day',
                child: _buildLineChart(
                  data:   _weeklyCalories,
                  labels: _weekDays,
                  color:  AppColors.primary,
                  target: target.toDouble(),
                ),
              ).animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 16),
            ],

            if (diet.recommendedMeals.isNotEmpty)
              _buildRecommendedCard(diet).animate().fadeIn(delay: 300.ms),

            _buildNutritionBreakdown(diet).animate().fadeIn(delay: 350.ms),
            const SizedBox(height: 80),
          ],
        );
      },
    );
  }

  Widget _buildNutritionBreakdown(DietProvider diet) => Container(
    padding: const EdgeInsets.all(16),
    margin:  const EdgeInsets.only(top: 16),
    decoration: BoxDecoration(
      color:        Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow:    AppColors.cardShadow,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Today's Nutrients",
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize:   15,
                color:      AppColors.textPrimary,
                fontFamily: 'Nunito')),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NutrientDot('Protein',   '${diet.nutritionStats['protein']}g',  AppColors.primary),
            _NutrientDot('Carbs',     '${diet.nutritionStats['carbs']}g',    AppColors.secondary),
            _NutrientDot('Fat',       '${diet.nutritionStats['fat']}g',      AppColors.accent),
            _NutrientDot('Fiber',     '${diet.nutritionStats['fiber']}g',    const Color(0xFF9B8DEF)),
          ],
        ),
      ],
    ),
  );

  Widget _buildRecommendedCard(DietProvider diet) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: AppColors.cardGradient,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.primary.withOpacity(0.2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Text('⭐', style: TextStyle(fontSize: 20)),
          SizedBox(width: 8),
          Expanded( // FIX: Expanded prevents title overflow
            child: Text('Rescheduled for Next Week',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize:   15,
                    color:      AppColors.primary,
                    fontFamily: 'Nunito')),
          ),
        ]),
        const SizedBox(height: 8),
        Text(
          '${diet.recommendedMeals.length} missed meals rescheduled to ensure complete nutrition.',
          style: const TextStyle(
              fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        ...diet.recommendedMeals.take(3).map((meal) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Text(meal.emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(meal.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize:   13,
                      color:      AppColors.textPrimary,
                      fontWeight: FontWeight.w500)),
            ),
            Text(meal.time,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textHint)),
          ]),
        )),
      ],
    ),
  );

  Widget _buildChartCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow:    AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize:   15,
                    color:      AppColors.textPrimary,
                    fontFamily: 'Nunito')),
            Text(subtitle,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            SizedBox(height: 150, child: child),
          ],
        ),
      );

  Widget _buildBarChart({
    required List<double> data,
    required List<String> labels,
    required Color color,
    required double maxY,
  }) =>
      BarChart(BarChartData(
        maxY: maxY,
        barGroups: data.asMap().entries.map((e) => BarChartGroupData(
          x: e.key,
          barRods: [BarChartRodData(
            toY:          e.value,
            color:        color,
            width:        18,
            borderRadius: BorderRadius.circular(6),
          )],
        )).toList(),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (v, _) => Text(
                labels[v.toInt()],
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary)),
          )),
          leftTitles: AxisTitles(sideTitles: SideTitles(
            showTitles:   true,
            reservedSize: 28,
            getTitlesWidget: (v, _) => Text(
                v.toInt().toString(),
                style: const TextStyle(
                    fontSize: 10, color: AppColors.textHint)),
          )),
          topTitles:   AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show:              true,
          drawVerticalLine:  false,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: Colors.grey.shade100, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
      ));

  Widget _buildLineChart({
    required List<double> data,
    required List<String> labels,
    required Color color,
    required double target,
  }) =>
      LineChart(LineChartData(
        lineBarsData: [
          LineChartBarData(
            spots: data.asMap().entries
                .map((e) => FlSpot(e.key.toDouble(), e.value))
                .toList(),
            isCurved:    true,
            color:       color,
            barWidth:    3,
            dotData:     FlDotData(show: true),
            belowBarData: BarAreaData(
                show: true, color: color.withOpacity(0.1)),
          ),
          LineChartBarData(
            spots: List.generate(7,
                    (i) => FlSpot(i.toDouble(), target)),
            isCurved:    false,
            color:       AppColors.error.withOpacity(0.5),
            barWidth:    1.5,
            dashArray:   [5, 5],
            dotData:     FlDotData(show: false),
          ),
        ],
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (v, _) => v.toInt() < labels.length
                ? Text(labels[v.toInt()],
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary))
                : const SizedBox.shrink(),
          )),
          leftTitles: AxisTitles(sideTitles: SideTitles(
            showTitles:   true,
            reservedSize: 40,
            getTitlesWidget: (v, _) => Text(
                v.toInt().toString(),
                style: const TextStyle(
                    fontSize: 10, color: AppColors.textHint)),
          )),
          topTitles:   AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show:             true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: Colors.grey.shade100, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
      ));
}

// ════════════════════════════════════════════════════════════════════════════
// MEDICATION PROGRESS TAB
// ════════════════════════════════════════════════════════════════════════════

class _MedicationProgressTab extends StatefulWidget {
  @override
  State<_MedicationProgressTab> createState() =>
      _MedicationProgressTabState();
}

class _MedicationProgressTabState extends State<_MedicationProgressTab> {
  List<double> _weeklyAdherence = [0, 0, 0, 0, 0, 0, 0];
  bool         _loadingStats    = true;
  final List<String> _weekDays  = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final childId = context.read<ChildProvider>().child?.id;
      if (childId != null && childId.isNotEmpty) {
        final result = await ApiService().getWeeklyProgress(childId);
        if (result['success'] == true && mounted) {
          final data = result['data'] as Map<String, dynamic>;
          final meds = data['medications'] as Map<String, dynamic>? ?? {};
          setState(() {
            const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
            for (int i = 0; i < 7; i++) {
              final d = meds[days[i]] as Map<String, dynamic>? ?? {};
              _weeklyAdherence[i] =
                  (d['adherence'] as num?)?.toDouble() ?? 0;
            }
            _loadingStats = false;
          });
          return;
        }
      }
    } catch (_) {}
    if (mounted) {
      final med   = context.read<MedicationProvider>();
      final today = DateTime.now().weekday - 1;
      setState(() {
        _weeklyAdherence[today] = (med.progressToday * 100);
        _loadingStats = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MedicationProvider>(
      builder: (_, med, __) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SummaryCard(
            title: "Today's Medications",
            color: AppColors.accent,
            items: [
              _SummaryItem('Given',
                  '${med.takenToday}', '✅'),
              _SummaryItem('Remaining',
                  '${med.totalToday - med.takenToday}', '⏳'),
              _SummaryItem('Missed',
                  '${med.missedMedicationsToday.length}', '❌'),
              _SummaryItem('Adherence',
                  '${(med.progressToday * 100).round()}%', '📊'),
            ],
          ).animate().fadeIn(),
          const SizedBox(height: 20),

          if (_loadingStats)
            const Center(child: CircularProgressIndicator())
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color:        Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow:    AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Weekly Adherence',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize:   15,
                          fontFamily: 'Nunito')),
                  const Text('Past 7 days (%)',
                      style: TextStyle(
                          fontSize: 12,
                          color:    AppColors.textSecondary)),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 150,
                    child: BarChart(BarChartData(
                      maxY: 100,
                      barGroups: _weeklyAdherence.asMap().entries
                          .map((e) => BarChartGroupData(
                        x: e.key,
                        barRods: [BarChartRodData(
                          toY: e.value,
                          color: e.value >= 100
                              ? AppColors.success
                              : e.value >= 75
                              ? AppColors.accent
                              : AppColors.error,
                          width:        18,
                          borderRadius: BorderRadius.circular(6),
                        )],
                      )).toList(),
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, _) => Text(
                              _weekDays[v.toInt()],
                              style: const TextStyle(
                                  fontSize: 11,
                                  color:    AppColors.textSecondary)),
                        )),
                        leftTitles: AxisTitles(sideTitles: SideTitles(
                          showTitles:   true,
                          reservedSize: 32,
                          getTitlesWidget: (v, _) => Text(
                              '${v.toInt()}%',
                              style: const TextStyle(
                                  fontSize: 9,
                                  color:    AppColors.textHint)),
                        )),
                        topTitles:   AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData:   FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                    )),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 16),

          ...med.medications.map((m) => Container(
            margin:  const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color:        Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow:    AppColors.cardShadow,
            ),
            child: Row(children: [
              Text(m.emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14)),
                  Text('${m.dosage} · ${m.type}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12,
                          color:    AppColors.textSecondary)),
                ],
              )),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: m.isTakenToday
                      ? AppColors.success.withOpacity(0.1)
                      : AppColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  m.isTakenToday ? '✅ Given' : '⏳ Pending',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize:   12,
                      color: m.isTakenToday
                          ? AppColors.success
                          : AppColors.error),
                ),
              ),
            ]),
          )),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// INSIGHTS TAB
// ════════════════════════════════════════════════════════════════════════════

class _InsightsTab extends StatelessWidget {
  const _InsightsTab();

  static const List<Map<String, dynamic>> _insights = [
    {
      'emoji': '🧠',
      'title': 'Omega-3 Impact',
      'text':  'Regular Omega-3 supplementation shows 23% improvement in social interaction in children with autism over 3 months.',
      'color': AppColors.primary,
    },
    {
      'emoji': '🌙',
      'title': 'Sleep & Magnesium',
      'text':  'Children receiving magnesium daily fall asleep 30% faster and experience less nighttime waking.',
      'color': Color(0xFF9B8DEF),
    },
    {
      'emoji': '🥗',
      'title': 'Gut-Brain Connection',
      'text':  '70% of autism children have gut issues. Probiotic-rich foods like idli, yogurt and curd improve behavioral symptoms.',
      'color': AppColors.secondary,
    },
    {
      'emoji': '🐟',
      'title': 'Fish Twice a Week',
      'text':  'Including fish twice a week provides DHA critical for brain development and reduces hyperactivity.',
      'color': Color(0xFF5EC4E8),
    },
    {
      'emoji': '🌿',
      'title': 'Turmeric & Saffron',
      'text':  'Curcumin in turmeric reduces neuroinflammation. Saffron acts as a natural serotonin booster improving mood.',
      'color': Color(0xFFFFB300),
    },
    {
      'emoji': '🚫',
      'title': 'Foods to Limit',
      'text':  'Artificial colors, preservatives and processed sugar worsen hyperactivity and behavioral challenges in autistic children.',
      'color': AppColors.error,
    },
    {
      'emoji': '⏰',
      'title': 'Routine Matters',
      'text':  'Consistent meal times every day significantly reduce mealtime anxiety. Try to keep within 15 minutes of schedule.',
      'color': AppColors.accent,
    },
    {
      'emoji': '🥚',
      'title': 'Choline for Brain',
      'text':  'Eggs are the richest source of choline, essential for acetylcholine production — critical for memory and attention.',
      'color': Color(0xFFFFCC02),
    },
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin:  const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            gradient:     AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('💡 Autism Nutrition Insights',
                  style: TextStyle(
                      color:      Colors.white,
                      fontSize:   16,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Nunito')),
              SizedBox(height: 6),
              Text(
                'Evidence-based nutrition facts for autism care and dietary management',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ).animate().fadeIn(),

        ..._insights.asMap().entries.map((entry) {
          final i     = entry.key;
          final item  = entry.value;
          final color = item['color'] as Color;
          return Container(
            margin:  const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color:        Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow:    AppColors.cardShadow,
              border: Border.all(color: color.withOpacity(0.2)),
            ),
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color:        color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                        child: Text(item['emoji'],
                            style: const TextStyle(fontSize: 22))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['title'],
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize:   14,
                              color:      color,
                              fontFamily: 'Nunito')),
                      const SizedBox(height: 4),
                      Text(item['text'],
                          style: const TextStyle(
                              fontSize: 13,
                              color:    AppColors.textSecondary,
                              height:   1.5)),
                    ],
                  )),
                ]),
          ).animate()
              .fadeIn(delay: Duration(milliseconds: i * 80))
              .slideX(begin: 0.05);
        }),
        const SizedBox(height: 80),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// HELPER WIDGETS
// ════════════════════════════════════════════════════════════════════════════

class _SummaryCard extends StatelessWidget {
  final String             title;
  final Color              color;
  final List<_SummaryItem> items;

  const _SummaryCard({
    required this.title,
    required this.color,
    required this.items,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color:        color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(18),
      border:       Border.all(color: color.withOpacity(0.2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize:   15,
                color:      color,
                fontFamily: 'Nunito')),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: items.map((item) => Expanded(
            child: Column(children: [
              Text(item.emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 6),
              Text(item.value,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize:   16,
                      color:      color)),
              Text(item.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 11,
                      color:    AppColors.textSecondary)),
            ]),
          )).toList(),
        ),
      ],
    ),
  );
}

class _SummaryItem {
  final String label, value, emoji;
  const _SummaryItem(this.label, this.value, this.emoji);
}

class _NutrientDot extends StatelessWidget {
  final String label, value;
  final Color  color;
  const _NutrientDot(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Column(children: [
    Container(
      width: 12, height: 12,
      decoration: BoxDecoration(
          color: color, shape: BoxShape.circle),
    ),
    const SizedBox(height: 6),
    Text(value,
        style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize:   14,
            color:      color)),
    Text(label,
        style: const TextStyle(
            fontSize: 11,
            color:    AppColors.textSecondary)),
  ]);
}