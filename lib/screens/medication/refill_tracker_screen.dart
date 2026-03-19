import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../models/medication_model.dart';
import '../../providers/medication_provider.dart';

class RefillTrackerScreen extends StatelessWidget {
  const RefillTrackerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF4CAF50),
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Refill Tracker', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
      ),
      body: Consumer<MedicationProvider>(
        builder: (_, provider, __) {
          final meds = provider.medications;
          return CustomScrollView(slivers: [
            // Summary header
            SliverToBoxAdapter(child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(children: [
                const Text('🔄', style: TextStyle(fontSize: 36)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Medication Stock', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16, fontFamily: 'Nunito')),
                  Text('${provider.needsRefillList.length} need refill soon', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ])),
                if (provider.needsRefillList.isNotEmpty)
                  Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.red.shade400, borderRadius: BorderRadius.circular(12)),
                      child: Text('${provider.needsRefillList.length} LOW', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
              ]),
            )),

            // Needs refill section
            if (provider.needsRefillList.isNotEmpty)
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Row(children: [
                    Text('🚨', style: TextStyle(fontSize: 18)),
                    SizedBox(width: 8),
                    Text('Needs Refill', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito', color: AppColors.error)),
                  ]),
                  const SizedBox(height: 10),
                  ...provider.needsRefillList.map((med) {
                    final idx = provider.medications.indexOf(med);
                    return _RefillCard(med: med, index: idx, onUpdate: (total, remaining, alert) async {
                      await provider.updateRefill(idx, totalQuantity: total, remainingQuantity: remaining, refillAlertAt: alert);
                    }).animate().fadeIn().shake(hz: 2, offset: const Offset(2, 0));
                  }),
                  const SizedBox(height: 16),
                ]),
              )),

            // All meds
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Text('💊', style: TextStyle(fontSize: 18)),
                  SizedBox(width: 8),
                  Text('All Medications', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito', color: AppColors.textPrimary)),
                ]),
                const SizedBox(height: 12),
                if (meds.isEmpty)
                  const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('No medications added yet.', style: TextStyle(color: AppColors.textSecondary))))
                else
                  ...meds.asMap().entries.map((e) =>
                      _RefillCard(med: e.value, index: e.key, onUpdate: (total, remaining, alert) async {
                        await provider.updateRefill(e.key, totalQuantity: total, remainingQuantity: remaining, refillAlertAt: alert);
                      }).animate().fadeIn(delay: Duration(milliseconds: e.key * 80))),
                const SizedBox(height: 80),
              ]),
            )),
          ]);
        },
      ),
    );
  }
}

class _RefillCard extends StatelessWidget {
  final MedicationModel med;
  final int index;
  final Future<void> Function(int total, int remaining, int alert) onUpdate;

  const _RefillCard({required this.med, required this.index, required this.onUpdate});

  void _showRefillDialog(BuildContext context) {
    final totalCtrl     = TextEditingController(text: med.totalQuantity?.toString() ?? '30');
    final remainingCtrl = TextEditingController(text: med.remainingQuantity?.toString() ?? '30');
    final alertCtrl     = TextEditingController(text: med.refillAlertAt?.toString() ?? '5');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Text(med.emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Expanded(child: Text('Update Stock: ${med.name}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, fontFamily: 'Nunito'))),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          _dialogField(totalCtrl, 'Total quantity bought', '30 tablets', Icons.inventory_2_outlined),
          const SizedBox(height: 12),
          _dialogField(remainingCtrl, 'Current remaining', '15 tablets', Icons.local_pharmacy_outlined),
          const SizedBox(height: 12),
          _dialogField(alertCtrl, 'Alert when remaining ≤', '5 tablets', Icons.notifications_outlined),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              onUpdate(
                int.tryParse(totalCtrl.text) ?? 30,
                int.tryParse(remainingCtrl.text) ?? 30,
                int.tryParse(alertCtrl.text) ?? 5,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4CAF50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Update', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _dialogField(TextEditingController ctrl, String label, String hint, IconData icon) =>
      TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: InputDecoration(
        labelText: label, hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF4CAF50)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF4CAF50), width: 2)),
      ));

  @override
  Widget build(BuildContext context) {
    final remaining = med.remainingQuantity;
    final total     = med.totalQuantity;
    final progress  = (total != null && total > 0 && remaining != null) ? remaining / total : null;
    final isLow     = med.needsRefill;
    final isEmpty   = remaining != null && remaining <= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isEmpty ? AppColors.error.withOpacity(0.05) : isLow ? AppColors.warning.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isEmpty ? AppColors.error.withOpacity(0.3) : isLow ? AppColors.warning.withOpacity(0.3) : Colors.grey.shade200),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(children: [
        Row(children: [
          Text(med.emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(med.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary))),
              if (isEmpty)
                _statusBadge('EMPTY', AppColors.error)
              else if (isLow)
                _statusBadge('LOW', AppColors.warning)
              else if (remaining != null)
                  _statusBadge('OK', AppColors.success),
            ]),
            const SizedBox(height: 3),
            Text(med.dosage, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ])),
          IconButton(
            onPressed: () => _showRefillDialog(context),
            icon: const Icon(Icons.edit_outlined, color: AppColors.accent, size: 20),
          ),
        ]),
        if (progress != null) ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 10,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(isEmpty ? AppColors.error : isLow ? AppColors.warning : AppColors.success),
              ),
            )),
            const SizedBox(width: 10),
            Text('$remaining/$total', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                color: isEmpty ? AppColors.error : isLow ? AppColors.warning : AppColors.success)),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: Text(
              isEmpty ? '❌ Out of stock! Refill immediately' : isLow ? '⚠️ Low stock — refill soon' : '✅ Stock is good',
              style: TextStyle(fontSize: 11, color: isEmpty ? AppColors.error : isLow ? AppColors.warning : AppColors.success, fontWeight: FontWeight.w600),
            )),
            if (med.lastRefillDate != null)
              Text('Last refill: ${_formatDate(med.lastRefillDate!)}', style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
          ]),
        ] else ...[
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _showRefillDialog(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFF4CAF50).withOpacity(0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3))),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_rounded, color: Color(0xFF4CAF50), size: 16),
                SizedBox(width: 4),
                Text('Set stock quantity', style: TextStyle(fontSize: 12, color: Color(0xFF4CAF50), fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _statusBadge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
    child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
  );

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
