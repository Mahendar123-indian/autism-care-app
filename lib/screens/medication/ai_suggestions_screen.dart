import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../models/medication_model.dart';
import '../../providers/medication_provider.dart';

class AISuggestionsScreen extends StatefulWidget {
  const AISuggestionsScreen({super.key});
  @override
  State<AISuggestionsScreen> createState() => _AISuggestionsScreenState();
}

class _AISuggestionsScreenState extends State<AISuggestionsScreen> {
  final List<String> _allConcerns = ['Sleep','Focus','Behavior','Digestion','Anxiety','Communication','Immunity','Energy','Mood'];
  final Set<String> _selectedConcerns = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await context.read<MedicationProvider>().loadAISuggestions(concerns: _selectedConcerns.toList());
  }

  Future<void> _checkInteractions() async {
    final result = await context.read<MedicationProvider>().checkInteractions();
    if (mounted) _showInteractionsDialog(result);
  }

  void _showInteractionsDialog(Map<String, dynamic> data) {
    final interactions = data['interactions'] as List? ?? [];
    final risk = data['overallRisk'] ?? 'low';
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Text(risk == 'low' ? '✅' : risk == 'medium' ? '⚠️' : '🚨', style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          const Text('Drug Interactions', style: TextStyle(fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
        ]),
        content: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: _riskColor(risk).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Text('Overall Risk: ${risk.toUpperCase()}', style: TextStyle(color: _riskColor(risk), fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 12),
            if (interactions.isEmpty)
              const Text('✅ No significant interactions found.', style: TextStyle(color: AppColors.success))
            else
              ...interactions.map((i) => _interactionCard(i as Map)),
            const SizedBox(height: 12),
            const Text('⚕️ Always consult your doctor before changing medications.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }

  Widget _interactionCard(Map i) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: _severityColor(i['severity'] ?? 'none').withOpacity(0.08),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: _severityColor(i['severity'] ?? 'none').withOpacity(0.3)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${i['med1']} + ${i['med2']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      const SizedBox(height: 4),
      Text(i['description'] ?? '', style: const TextStyle(fontSize: 12)),
      if (i['recommendation'] != null) ...[
        const SizedBox(height: 4),
        Text('💡 ${i['recommendation']}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    ]),
  );

  Color _riskColor(String r) => r == 'high' ? AppColors.error : r == 'medium' ? AppColors.warning : AppColors.success;
  Color _severityColor(String s) => s == 'major' ? AppColors.error : s == 'moderate' ? AppColors.warning : AppColors.success;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 180, pinned: true,
          backgroundColor: const Color(0xFF6C63FF),
          leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
          actions: [IconButton(icon: const Icon(Icons.warning_amber_rounded, color: Colors.white), tooltip: 'Check Interactions', onPressed: _checkInteractions)],
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF9C88FF)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
              padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Text('🤖', style: TextStyle(fontSize: 30)),
                  const SizedBox(width: 10),
                  const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('AI Supplement Advisor', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
                    Text('Personalized for your child', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ])),
                ]),
                const SizedBox(height: 12),
                Consumer<MedicationProvider>(builder: (_, p, __) => Wrap(spacing: 8, runSpacing: 6, children: [
                  _chip('⚖️ ${p.childWeightKg}kg'),
                  _chip('🧒 ${(p.childAgeMonths / 12).toStringAsFixed(1)}yrs'),
                  _chip('🧠 AI Powered'),
                ])),
              ]),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _buildConcernFilter(),
              const SizedBox(height: 20),
              Consumer<MedicationProvider>(builder: (_, provider, __) {
                if (provider.isAILoading) return _buildShimmer();
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('🎯', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Text('${provider.aiSuggestions.length} Recommendations',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, fontFamily: 'Nunito', color: AppColors.textPrimary)),
                  ]),
                  const SizedBox(height: 12),
                  if (provider.aiSuggestions.isEmpty)
                    _buildEmptyState()
                  else
                    ...provider.aiSuggestions.asMap().entries.map((e) =>
                        _AISuggestionCard(med: e.value, index: e.key, onAdd: () => _addMedication(provider, e.value))
                            .animate().fadeIn(delay: Duration(milliseconds: e.key * 100)).slideY(begin: 0.1)),
                  const SizedBox(height: 16),
                  _buildDisclaimer(),
                  const SizedBox(height: 80),
                ]);
              }),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _buildConcernFilter() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('🎯 Filter by Concern', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito', color: AppColors.textPrimary)),
    const SizedBox(height: 10),
    Wrap(spacing: 8, runSpacing: 8, children: _allConcerns.map((c) {
      final selected = _selectedConcerns.contains(c);
      return GestureDetector(
        onTap: () { setState(() { selected ? _selectedConcerns.remove(c) : _selectedConcerns.add(c); }); },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF6C63FF).withOpacity(0.12) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? const Color(0xFF6C63FF) : Colors.grey.shade300, width: selected ? 2 : 1),
          ),
          child: Text(c, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? const Color(0xFF6C63FF) : AppColors.textSecondary)),
        ),
      );
    }).toList()),
    if (_selectedConcerns.isNotEmpty) ...[
      const SizedBox(height: 12),
      SizedBox(width: double.infinity, child: ElevatedButton.icon(
        onPressed: _load,
        icon: const Icon(Icons.auto_awesome_rounded, size: 16, color: Colors.white),
        label: const Text('Regenerate Suggestions', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      )),
    ],
  ]);

  Widget _buildShimmer() => Column(children: List.generate(3, (i) => Container(
    margin: const EdgeInsets.only(bottom: 12), height: 160,
    decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(18)),
  ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1200.ms)));

  Widget _buildEmptyState() => Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(children: [
    const Text('🤖', style: TextStyle(fontSize: 56)),
    const SizedBox(height: 12),
    const Text('No suggestions yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
    const SizedBox(height: 8),
    ElevatedButton(onPressed: _load, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF)),
        child: const Text('Get AI Suggestions', style: TextStyle(color: Colors.white))),
  ])));

  Widget _buildDisclaimer() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.amber.shade200)),
    child: const Row(children: [
      Text('⚕️', style: TextStyle(fontSize: 20)),
      SizedBox(width: 10),
      Expanded(child: Text('AI suggestions are based on research. Always consult your pediatrician before starting any supplement.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary))),
    ]),
  );

  Widget _chip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
    child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
  );

  Future<void> _addMedication(MedicationProvider provider, MedicationModel med) async {
    await provider.addAISuggestion(med);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('✅ ${med.name} added!'), backgroundColor: AppColors.success,
      behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }
}

class _AISuggestionCard extends StatefulWidget {
  final MedicationModel med;
  final int index;
  final VoidCallback onAdd;
  const _AISuggestionCard({required this.med, required this.index, required this.onAdd});
  @override
  State<_AISuggestionCard> createState() => _AISuggestionCardState();
}

class _AISuggestionCardState extends State<_AISuggestionCard> {
  bool _expanded = false;
  @override
  Widget build(BuildContext context) {
    final score = widget.med.priorityScore ?? 5;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF6C63FF).withOpacity(0.15)), boxShadow: AppColors.cardShadow),
      child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        Row(children: [
          Container(width: 54, height: 54,
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF9C88FF)]), borderRadius: BorderRadius.circular(14)),
              child: Center(child: Text(widget.med.emoji, style: const TextStyle(fontSize: 26)))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(widget.med.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.textPrimary))),
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _priorityColor(score).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: Text('P$score', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _priorityColor(score)))),
            ]),
            const SizedBox(height: 3),
            Text('${widget.med.dosage} • ${widget.med.type}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            if (widget.med.category != null)
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFF6C63FF).withOpacity(0.08), borderRadius: BorderRadius.circular(6)),
                  child: Text(widget.med.category!.toUpperCase(), style: const TextStyle(fontSize: 10, color: Color(0xFF6C63FF), fontWeight: FontWeight.w700))),
          ])),
        ]),
        if (widget.med.aiReason != null) ...[
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFF6C63FF).withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('🤖', style: TextStyle(fontSize: 14)),
                const SizedBox(width: 8),
                Expanded(child: Text(widget.med.aiReason!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontStyle: FontStyle.italic))),
              ])),
        ],
        if (_expanded) ...[
          const SizedBox(height: 12),
          if (widget.med.foodSources.isNotEmpty) _detailRow('🥗 Food Sources', widget.med.foodSources.join(', ')),
          if (widget.med.naturalAlternative != null) _detailRow('🌿 Natural Alt', widget.med.naturalAlternative!),
          if (widget.med.sideEffects != null) _detailRow('⚠️ Side Effects', widget.med.sideEffects!),
          if (widget.med.notes != null) _detailRow('💡 Note', widget.med.notes!),
        ],
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: () => setState(() => _expanded = !_expanded),
            icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more, size: 16, color: const Color(0xFF6C63FF)),
            label: Text(_expanded ? 'Less' : 'Details', style: const TextStyle(color: Color(0xFF6C63FF), fontWeight: FontWeight.w600, fontSize: 13)),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF6C63FF)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(vertical: 8)),
          )),
          const SizedBox(width: 10),
          Expanded(child: ElevatedButton.icon(
            onPressed: widget.onAdd,
            icon: const Icon(Icons.add_rounded, size: 16, color: Colors.white),
            label: const Text('Add', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(vertical: 8)),
          )),
        ]),
      ])),
    );
  }

  Widget _detailRow(String label, String value) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    SizedBox(width: 110, child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
    Expanded(child: Text(value, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
  ]));

  Color _priorityColor(int score) => score >= 8 ? AppColors.error : score >= 6 ? AppColors.warning : AppColors.success;
}
