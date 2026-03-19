import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/medication_provider.dart';

class MedicationAnalyticsScreen extends StatefulWidget {
  const MedicationAnalyticsScreen({super.key});
  @override
  State<MedicationAnalyticsScreen> createState() => _MedicationAnalyticsScreenState();
}

class _MedicationAnalyticsScreenState extends State<MedicationAnalyticsScreen> {
  bool _showMonthly = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Consumer<MedicationProvider>(
        builder: (_, provider, __) {
          final weekData  = provider.last7DaysAdherence;
          final monthData = provider.getMonthlyAdherence();
          final data      = _showMonthly ? monthData : weekData;

          return CustomScrollView(slivers: [
            SliverAppBar(
              expandedHeight: 200, pinned: true,
              backgroundColor: const Color(0xFF2196F3),
              leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF42A5F5)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                  padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Row(children: [
                      Text('📊', style: TextStyle(fontSize: 30)),
                      SizedBox(width: 10),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Medication Analytics', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
                        Text('Track adherence & behavior patterns', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      ]),
                    ]),
                    const SizedBox(height: 16),
                    Row(children: [
                      _statChip('🔥 ${provider.currentStreak}d streak'),
                      const SizedBox(width: 8),
                      _statChip('📈 ${(provider.overallWeeklyAdherence * 100).round()}% weekly'),
                      const SizedBox(width: 8),
                      _statChip('💊 ${provider.takenToday}/${provider.totalToday} today'),
                    ]),
                  ]),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Summary Cards
                  _buildSummaryCards(provider),
                  const SizedBox(height: 20),

                  // Period Toggle
                  Row(children: [
                    const Text('📅', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    const Text('Adherence Chart', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito', color: AppColors.textPrimary)),
                    const Spacer(),
                    _periodToggle(),
                  ]),
                  const SizedBox(height: 16),

                  // Bar Chart
                  _buildBarChart(data),
                  const SizedBox(height: 24),

                  // Per-medication stats
                  _buildPerMedicationStats(provider),
                  const SizedBox(height: 24),

                  // Streak Calendar
                  _buildStreakCalendar(provider),
                  const SizedBox(height: 80),
                ]),
              ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _buildSummaryCards(provider) => Row(children: [
    Expanded(child: _summaryCard('🔥', 'Streak', '${provider.currentStreak} days', const Color(0xFFFF7043))),
    const SizedBox(width: 10),
    Expanded(child: _summaryCard('📈', '7-Day', '${(provider.overallWeeklyAdherence * 100).round()}%', const Color(0xFF4CAF50))),
    const SizedBox(width: 10),
    Expanded(child: _summaryCard('💊', 'Total', '${provider.medications.length} meds', const Color(0xFF2196F3))),
  ].animate().fadeIn().slideY(begin: 0.1));

  Widget _summaryCard(String emoji, String label, String value, Color color) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: AppColors.cardShadow),
    child: Column(children: [
      Text(emoji, style: const TextStyle(fontSize: 24)),
      const SizedBox(height: 6),
      Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color, fontFamily: 'Nunito')),
      Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
    ]),
  );

  Widget _periodToggle() => Container(
    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      _toggleBtn('7D', !_showMonthly),
      _toggleBtn('30D', _showMonthly),
    ]),
  );

  Widget _toggleBtn(String text, bool active) => GestureDetector(
    onTap: () => setState(() => _showMonthly = text == '30D'),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: active ? AppColors.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.textSecondary)),
    ),
  );

  Widget _buildBarChart(List<Map<String, dynamic>> data) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: AppColors.cardShadow),
    child: Column(children: [
      SizedBox(
        height: 160,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: data.map((d) {
            final adherence = (d['adherence'] as double).clamp(0.0, 1.0);
            final label     = _showMonthly
                ? '${(d['date'] as DateTime).day}'
                : d['dayName'] as String;
            final isToday = (d['date'] as DateTime).day == DateTime.now().day;
            return Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text('${(adherence * 100).round()}%',
                  style: TextStyle(fontSize: _showMonthly ? 7 : 9,
                      fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 600),
                height: adherence * 100,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isToday
                        ? [const Color(0xFFFF7043), const Color(0xFFFFAB91)]
                        : adherence >= 0.8
                        ? [const Color(0xFF4CAF50), const Color(0xFF81C784)]
                        : adherence >= 0.5
                        ? [const Color(0xFFFFC107), const Color(0xFFFFD54F)]
                        : [const Color(0xFFEF5350), const Color(0xFFEF9A9A)],
                    begin: Alignment.bottomCenter, end: Alignment.topCenter,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(fontSize: _showMonthly ? 8 : 10, color: isToday ? AppColors.accent : AppColors.textSecondary, fontWeight: isToday ? FontWeight.w800 : FontWeight.normal)),
            ]));
          }).toList(),
        ),
      ),
      const SizedBox(height: 12),
      // Legend
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _legendItem(const Color(0xFF4CAF50), '≥80%'),
        const SizedBox(width: 12),
        _legendItem(const Color(0xFFFFC107), '50-80%'),
        const SizedBox(width: 12),
        _legendItem(const Color(0xFFEF5350), '<50%'),
        const SizedBox(width: 12),
        _legendItem(const Color(0xFFFF7043), 'Today'),
      ]),
    ]),
  );

  Widget _legendItem(Color color, String label) => Row(children: [
    Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
  ]);

  Widget _buildPerMedicationStats(provider) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Row(children: [
      Text('💊', style: TextStyle(fontSize: 18)),
      SizedBox(width: 8),
      Text('Per Medication Stats', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito', color: AppColors.textPrimary)),
    ]),
    const SizedBox(height: 12),
    ...provider.medications.asMap().entries.map((e) {
      final med  = e.value;
      final pct  = (med.weeklyAdherence * 100).round();
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
        child: Row(children: [
          Text(med.emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(med.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary))),
              Text('$pct%', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13,
                  color: pct >= 80 ? AppColors.success : pct >= 50 ? AppColors.warning : AppColors.error)),
            ]),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: med.weeklyAdherence,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(
                    pct >= 80 ? AppColors.success : pct >= 50 ? AppColors.warning : AppColors.error),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 4),
            Text('${med.takenLast7Days} taken this week • ${med.takenLast30Days} this month',
                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
          ])),
        ]),
      ).animate().fadeIn(delay: Duration(milliseconds: e.key * 80));
    }),
  ]);

  Widget _buildStreakCalendar(provider) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Row(children: [
      Text('🗓️', style: TextStyle(fontSize: 18)),
      SizedBox(width: 8),
      Text('Last 30 Days', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito', color: AppColors.textPrimary)),
    ]),
    const SizedBox(height: 12),
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: AppColors.cardShadow),
      child: Wrap(spacing: 6, runSpacing: 6, children: List.generate(30, (i) {
        final day      = DateTime.now().subtract(Duration(days: 29 - i));
        final isToday  = day.day == DateTime.now().day && day.month == DateTime.now().month;
        final allTaken = provider.medications.where((m) => m.isActive).every((m) =>
            m.takenAt.any((t) => t.year == day.year && t.month == day.month && t.day == day.day));
        final anyTaken = provider.medications.where((m) => m.isActive).any((m) =>
            m.takenAt.any((t) => t.year == day.year && t.month == day.month && t.day == day.day));
        return Container(
          width: 32, height: 32,
          decoration: BoxDecoration(
            color: allTaken ? AppColors.success : anyTaken ? AppColors.warning : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
            border: isToday ? Border.all(color: AppColors.accent, width: 2) : null,
          ),
          child: Center(child: Text('${day.day}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
              color: allTaken || anyTaken ? Colors.white : AppColors.textSecondary))),
        );
      })),
    ),
    const SizedBox(height: 8),
    Row(children: [
      _legendItem(AppColors.success, 'All taken'),
      const SizedBox(width: 12),
      _legendItem(AppColors.warning, 'Partial'),
      const SizedBox(width: 12),
      _legendItem(Colors.grey.shade300, 'Missed'),
    ]),
  ]);

  Widget _statChip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
    child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
  );
}
