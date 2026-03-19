import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/medication_provider.dart';

class MedicationHistoryScreen extends StatefulWidget {
  const MedicationHistoryScreen({super.key});
  @override
  State<MedicationHistoryScreen> createState() => _MedicationHistoryScreenState();
}

class _MedicationHistoryScreenState extends State<MedicationHistoryScreen> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C27B0),
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Medication History', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
      ),
      body: Consumer<MedicationProvider>(
        builder: (_, provider, __) {
          // Build unified history from all medications
          final allEvents = <Map<String, dynamic>>[];
          for (final med in provider.medications) {
            for (final takenTime in med.takenAt) {
              allEvents.add({'med': med, 'date': takenTime, 'type': 'taken'});
            }
          }
          // Sort by date descending
          allEvents.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

          // Group by date
          final grouped = <String, List<Map<String, dynamic>>>{};
          for (final e in allEvents) {
            final date = e['date'] as DateTime;
            final key  = '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';
            grouped.putIfAbsent(key, () => []).add(e);
          }

          return Column(children: [
            // Summary
            Container(
              padding: const EdgeInsets.all(16),
              color: const Color(0xFF9C27B0),
              child: Row(children: [
                _summaryItem('📅', 'Total Days', '${grouped.keys.length}'),
                _summaryItem('💊', 'Total Doses', '${allEvents.length}'),
                _summaryItem('📈', 'This Month', '${provider.medications.fold(0, (sum, m) => sum + m.takenLast30Days)}'),
              ]),
            ),
            // Filter
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Colors.white,
              child: Row(children: [
                const Text('Filter:', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(width: 10),
                ..._filterOptions(provider),
              ]),
            ),
            // History list
            Expanded(
              child: allEvents.isEmpty
                  ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('📋', style: TextStyle(fontSize: 48)),
                SizedBox(height: 12),
                Text('No history yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                SizedBox(height: 8),
                Text('Start marking medications as given', style: TextStyle(color: AppColors.textSecondary)),
              ]))
                  : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: grouped.keys.length,
                itemBuilder: (_, i) {
                  final dateKey = grouped.keys.elementAt(i);
                  final events  = grouped[dateKey]!;
                  final date    = DateTime.parse(dateKey);
                  return _buildDaySection(date, events, i);
                },
              ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _buildDaySection(DateTime date, List<Map<String, dynamic>> events, int index) {
    final isToday     = _isToday(date);
    final isYesterday = _isYesterday(date);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: isToday ? AppColors.accent : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              isToday ? 'Today' : isYesterday ? 'Yesterday' : '${date.day} ${_monthName(date.month)} ${date.year}',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12,
                  color: isToday ? Colors.white : AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Text('${events.length} doses', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ]),
      ),
      ...events.asMap().entries.map((e) => _buildEventCard(e.value, index * 10 + e.key)),
      const SizedBox(height: 8),
    ]);
  }

  Widget _buildEventCard(Map<String, dynamic> event, int animIdx) {
    final med  = event['med'];
    final date = event['date'] as DateTime;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(14),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(children: [
        Container(width: 44, height: 44,
            decoration: BoxDecoration(color: AppColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            child: Center(child: Text(med.emoji, style: const TextStyle(fontSize: 22)))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(med.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary)),
          Text('${med.dosage} • ${med.type}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: const Text('✅ Given', style: TextStyle(fontSize: 10, color: AppColors.success, fontWeight: FontWeight.w700))),
          const SizedBox(height: 4),
          Text('${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
        ]),
      ]),
    ).animate().fadeIn(delay: Duration(milliseconds: animIdx * 30));
  }

  List<Widget> _filterOptions(provider) {
    final options = ['All', ...provider.medications.map((m) => m.name as String)];
    return options.take(4).map((o) => GestureDetector(
      onTap: () => setState(() => _filter = o),
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: _filter == o ? const Color(0xFF9C27B0).withOpacity(0.1) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _filter == o ? const Color(0xFF9C27B0) : Colors.transparent),
        ),
        child: Text(o == 'All' ? o : o.split(' ').first,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                color: _filter == o ? const Color(0xFF9C27B0) : AppColors.textSecondary)),
      ),
    )).toList();
  }

  Widget _summaryItem(String emoji, String label, String value) => Expanded(child: Column(children: [
    Text(emoji, style: const TextStyle(fontSize: 22)),
    Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16, fontFamily: 'Nunito')),
    Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
  ]));

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }
  bool _isYesterday(DateTime d) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return d.year == yesterday.year && d.month == yesterday.month && d.day == yesterday.day;
  }
  String _monthName(int m) => ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][m-1];
}
