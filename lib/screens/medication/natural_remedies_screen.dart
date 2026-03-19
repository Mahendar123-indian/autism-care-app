import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/medication_provider.dart';

class NaturalRemediesScreen extends StatefulWidget {
  const NaturalRemediesScreen({super.key});
  @override
  State<NaturalRemediesScreen> createState() => _NaturalRemediesScreenState();
}

class _NaturalRemediesScreenState extends State<NaturalRemediesScreen> {
  String? _selectedMed;
  String  _selectedConcern = 'General wellness';
  Map<String, dynamic>? _result;
  bool _isLoading = false;

  final List<String> _concerns = ['General wellness','Sleep','Focus','Behavior','Digestion','Anxiety','Immunity','Mood'];

  Future<void> _load() async {
    if (_selectedMed == null) return;
    setState(() { _isLoading = true; _result = null; });
    final result = await context.read<MedicationProvider>().getNaturalRemedies(_selectedMed!, _selectedConcern);
    setState(() { _result = result; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF4CAF50),
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Natural Remedies', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
      ),
      body: Consumer<MedicationProvider>(
        builder: (_, provider, __) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF43A047)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(children: [
                Text('🌿', style: TextStyle(fontSize: 36)),
                SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Natural Alternatives', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16, fontFamily: 'Nunito')),
                  Text('Food-based alternatives & complementary approaches', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ])),
              ]),
            ),
            const SizedBox(height: 20),

            // Select medication
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: AppColors.cardShadow),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Select Medication', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito')),
                const SizedBox(height: 12),
                if (provider.medications.isEmpty)
                  const Text('No medications added yet.', style: TextStyle(color: AppColors.textSecondary))
                else
                  Wrap(spacing: 8, runSpacing: 8, children: provider.medications.map((med) =>
                      GestureDetector(
                        onTap: () => setState(() => _selectedMed = med.name),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: _selectedMed == med.name ? const Color(0xFF4CAF50).withOpacity(0.1) : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _selectedMed == med.name ? const Color(0xFF4CAF50) : Colors.transparent, width: 2),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(med.emoji, style: const TextStyle(fontSize: 16)),
                            const SizedBox(width: 6),
                            Text(med.name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                                color: _selectedMed == med.name ? const Color(0xFF4CAF50) : AppColors.textSecondary)),
                          ]),
                        ),
                      )).toList()),
              ]),
            ),
            const SizedBox(height: 16),

            // Concern selector
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: AppColors.cardShadow),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Primary Concern', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito')),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: _concerns.map((c) =>
                    GestureDetector(
                      onTap: () => setState(() => _selectedConcern = c),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _selectedConcern == c ? const Color(0xFF4CAF50).withOpacity(0.1) : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _selectedConcern == c ? const Color(0xFF4CAF50) : Colors.transparent),
                        ),
                        child: Text(c, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                            color: _selectedConcern == c ? const Color(0xFF4CAF50) : AppColors.textSecondary)),
                      ),
                    )).toList()),
                const SizedBox(height: 14),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(
                  onPressed: _selectedMed == null || _isLoading ? null : _load,
                  icon: _isLoading
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.eco_rounded, color: Colors.white, size: 18),
                  label: Text(_isLoading ? 'Loading...' : 'Get Natural Alternatives',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                )),
              ]),
            ),

            // Results
            if (_result != null) ...[
              const SizedBox(height: 20),
              _buildResults(_result!).animate().fadeIn().slideY(begin: 0.1),
            ],
            const SizedBox(height: 80),
          ]),
        ),
      ),
    );
  }

  Widget _buildResults(Map<String, dynamic> r) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _resultSection('🥗 Food Alternatives', r['foodAlternatives'], const Color(0xFF4CAF50)),
    const SizedBox(height: 12),
    _resultSection('🏃 Lifestyle Changes', r['lifestyleChanges'], const Color(0xFF2196F3)),
    const SizedBox(height: 12),
    _resultSection('🍽️ Dietary Tips', r['dietaryTips'], const Color(0xFFFF9800)),
    const SizedBox(height: 12),
    _resultSection('🧘 Complementary Therapies', r['complementaryTherapies'], const Color(0xFF9C27B0)),
    const SizedBox(height: 12),
    if (r['whenToUseSupplements'] != null)
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFF4CAF50).withOpacity(0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('💡 When to Use Supplements', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF4CAF50))),
          const SizedBox(height: 6),
          Text(r['whenToUseSupplements'].toString(), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
      ),
    const SizedBox(height: 12),
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.amber.shade200)),
      child: Row(children: [
        const Text('⚕️', style: TextStyle(fontSize: 20)),
        const SizedBox(width: 10),
        Expanded(child: Text(r['safetyNote']?.toString() ?? 'Always consult your pediatrician.', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
      ]),
    ),
  ]);

  Widget _resultSection(String title, dynamic items, Color color) {
    final list = items as List? ?? [];
    if (list.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: AppColors.cardShadow),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, fontFamily: 'Nunito', color: color)),
        const SizedBox(height: 10),
        ...list.map((item) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 6, height: 6, margin: const EdgeInsets.only(top: 5, right: 8), decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          Expanded(child: Text(item.toString(), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
        ]))),
      ]),
    );
  }
}
