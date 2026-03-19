import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/medication_provider.dart';

class DosageCalculatorScreen extends StatefulWidget {
  const DosageCalculatorScreen({super.key});
  @override
  State<DosageCalculatorScreen> createState() => _DosageCalculatorScreenState();
}

class _DosageCalculatorScreenState extends State<DosageCalculatorScreen> {
  final _nameCtrl   = TextEditingController();
  final _weightCtrl = TextEditingController();
  String _selectedType = 'tablet';
  Map<String, dynamic>? _result;
  bool _isCalculating = false;

  final List<Map<String, String>> _commonMeds = [
    {'name': 'Vitamin D3',        'emoji': '☀️'},
    {'name': 'Omega-3 Fish Oil',  'emoji': '🐟'},
    {'name': 'Magnesium',         'emoji': '🌙'},
    {'name': 'Vitamin B6',        'emoji': '🧠'},
    {'name': 'Zinc',              'emoji': '⚡'},
    {'name': 'Iron',              'emoji': '💪'},
    {'name': 'Calcium',           'emoji': '🦴'},
    {'name': 'Probiotics',        'emoji': '🦠'},
    {'name': 'Melatonin',         'emoji': '😴'},
    {'name': 'Vitamin C',         'emoji': '🍊'},
  ];

  @override
  void initState() {
    super.initState();
    final provider = context.read<MedicationProvider>();
    _weightCtrl.text = provider.childWeightKg.toString();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  Future<void> _calculate() async {
    if (_nameCtrl.text.isEmpty) return;
    setState(() { _isCalculating = true; _result = null; });
    final result = await context.read<MedicationProvider>().calculateDosage(
      name: _nameCtrl.text.trim(), type: _selectedType,
    );
    setState(() { _result = result; _isCalculating = false; });
  }

  Color _warningColor(String level) {
    switch (level) {
      case 'consult_doctor': return AppColors.error;
      case 'caution':        return AppColors.warning;
      default:               return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF00BCD4),
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Dosage Calculator', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF00BCD4), Color(0xFF4DD0E1)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Consumer<MedicationProvider>(builder: (_, p, __) => Row(children: [
              const Text('💊', style: TextStyle(fontSize: 36)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Smart Dosage Calculator', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16, fontFamily: 'Nunito')),
                Text('Age: ${(p.childAgeMonths / 12).toStringAsFixed(1)} yrs • Weight: ${p.childWeightKg}kg',
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ])),
            ])),
          ),
          const SizedBox(height: 20),

          // Quick select common meds
          const Text('⚡ Quick Select', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito', color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: ListView(scrollDirection: Axis.horizontal, children: _commonMeds.map((m) =>
                GestureDetector(
                  onTap: () { setState(() => _nameCtrl.text = m['name']!); },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: _nameCtrl.text == m['name'] ? const Color(0xFF00BCD4).withOpacity(0.12) : Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: _nameCtrl.text == m['name'] ? const Color(0xFF00BCD4) : Colors.grey.shade300),
                    ),
                    child: Text('${m['emoji']} ${m['name']}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                        color: _nameCtrl.text == m['name'] ? const Color(0xFF00BCD4) : AppColors.textSecondary)),
                  ),
                )).toList()),
          ),
          const SizedBox(height: 20),

          // Input form
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: AppColors.cardShadow),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Enter Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito')),
              const SizedBox(height: 14),
              TextField(
                controller: _nameCtrl,
                decoration: _inputDeco('Medication name', Icons.medication_rounded),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _weightCtrl,
                keyboardType: TextInputType.number,
                decoration: _inputDeco('Child weight (kg)', Icons.monitor_weight_outlined),
              ),
              const SizedBox(height: 12),
              const Text('Type:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: ['tablet', 'syrup', 'drops', 'powder', 'injection'].map((t) =>
                  GestureDetector(
                    onTap: () => setState(() => _selectedType = t),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _selectedType == t ? const Color(0xFF00BCD4).withOpacity(0.1) : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _selectedType == t ? const Color(0xFF00BCD4) : Colors.transparent),
                      ),
                      child: Text(t[0].toUpperCase() + t.substring(1),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                              color: _selectedType == t ? const Color(0xFF00BCD4) : AppColors.textSecondary)),
                    ),
                  )).toList()),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: ElevatedButton.icon(
                onPressed: _isCalculating ? null : _calculate,
                icon: _isCalculating
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.calculate_rounded, color: Colors.white, size: 18),
                label: Text(_isCalculating ? 'Calculating...' : 'Calculate Safe Dosage',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00BCD4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              )),
            ]),
          ),

          // Result
          if (_result != null) ...[
            const SizedBox(height: 20),
            _buildResult(_result!).animate().fadeIn().slideY(begin: 0.1),
          ],
          const SizedBox(height: 80),
        ]),
      ),
    );
  }

  Widget _buildResult(Map<String, dynamic> r) {
    final level = r['warningLevel'] ?? 'safe';
    final color = _warningColor(level);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.4), width: 2),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(level == 'safe' ? '✅' : level == 'caution' ? '⚠️' : '🚨', style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Text('Dosage Result', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: color, fontFamily: 'Nunito')),
        ]),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
          child: Column(children: [
            Text(r['recommendedDosage'] ?? '-',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: color, fontFamily: 'Nunito')),
            Text(r['frequency'] ?? '', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ]),
        ),
        const SizedBox(height: 14),
        if (r['bestTime'] != null) _resultRow('⏰ Best Time', r['bestTime']),
        if (r['maxDailyDose'] != null) _resultRow('🔴 Max Daily', r['maxDailyDose']),
        if (r['instructions'] != null) _resultRow('💡 Instructions', r['instructions']),
        if (r['overdoseSign'] != null) _resultRow('⚠️ Watch For', r['overdoseSign']),
        if (r['warnings'] != null && (r['warnings'] as List).isNotEmpty) ...[
          const SizedBox(height: 10),
          ...((r['warnings'] as List).map((w) => Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.error.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              const Text('⚠️', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 8),
              Expanded(child: Text(w.toString(), style: const TextStyle(fontSize: 12, color: AppColors.error))),
            ]),
          ))),
        ],
        const SizedBox(height: 10),
        const Text('⚕️ Always confirm with your pediatrician before administering.',
            style: TextStyle(fontSize: 10, color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
      ]),
    );
  }

  Widget _resultRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 120, child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
      Expanded(child: Text(value, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
    ]),
  );

  InputDecoration _inputDeco(String hint, IconData icon) => InputDecoration(
    hintText: hint, prefixIcon: Icon(icon, color: const Color(0xFF00BCD4)),
    filled: true, fillColor: Colors.grey.shade50,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00BCD4), width: 2)),
  );
}
