import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../models/medication_model.dart';
import '../../providers/medication_provider.dart';
import '../../providers/child_provider.dart';
import '../../services/notification_service.dart';
import 'medication_time_picker.dart';

class MedicationScreen extends StatefulWidget {
  const MedicationScreen({super.key});

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {
  // ✅ Must match _maxSlotsPerMedication in medication_time_picker.dart
  // and _slotsPerMedication in notification_service.dart — all three are 100.
  static const int _slotsPerMedication = 100;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final child = context.read<ChildProvider>().child;
      context.read<MedicationProvider>().loadMedications(
        childId: child?.id,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppColors.accent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded,
                  color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                onPressed: () => _showAddMedicationSheet(context),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(background: _buildHeader()),
          ),

          Consumer<MedicationProvider>(
            builder: (_, med, __) {
              if (med.isLoading) {
                return const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (med.missedMedicationsToday.isNotEmpty)
                        _buildMissedWarning(med).animate().fadeIn(),
                      const SizedBox(height: 4),
                      if (med.nextMedication != null)
                        _buildNextMedCard(med).animate().fadeIn(),
                      const SizedBox(height: 20),
                      _sectionHeader(
                        '💊 Today\'s Medications',
                        '${med.takenToday}/${med.totalToday} taken',
                      ),
                      const SizedBox(height: 12),
                      if (med.medications.isEmpty)
                        _buildEmptyState()
                      else
                        ...med.medications.asMap().entries.map((entry) =>
                            _MedicationCard(
                              med:      entry.value,
                              index:    entry.key,
                              onTake:   () => med.markMedicationTaken(
                                  entry.key),
                              onToggle: () => _handleToggle(
                                  med, entry.key),
                              onDelete: () => _confirmDelete(
                                  context, med, entry.key),
                              onAlarm:  () => _openTimePicker(
                                  context, med, entry.key),
                            )
                                .animate()
                                .fadeIn(delay: Duration(
                                milliseconds: entry.key * 80))
                                .slideX(begin: 0.05)),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Open Time Picker ──────────────────────────────────────────────────────
  void _openTimePicker(
      BuildContext context, MedicationProvider med, int index) {
    final medication = med.medications[index];
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MedicationTimePickerScreen(
          medicationIndex: index,
          medicationName:  medication.name,
          medicationEmoji: medication.emoji,
          dosage:          medication.dosage,
          currentTimes:    medication.times,
        ),
      ),
    );
  }

  // ── Toggle active state ───────────────────────────────────────────────────
  // ✅ FIX: When a medication is toggled OFF, cancel all its alarms so they
  // don't keep ringing for a disabled medication. When toggled back ON,
  // reschedule them from the medication's saved times.
  Future<void> _handleToggle(MedicationProvider med, int index) async {
    final medication    = med.medications[index];
    final willBeActive  = !medication.isActive;

    med.toggleActive(index);

    final child     = context.read<ChildProvider>().child;
    final childName = child?.name ?? 'your child';

    if (!willBeActive) {
      // Toggled OFF → cancel all alarms for this medication
      await NotificationService.instance.cancelAllAlarmsForMedication(
        index,
        maxSlots: _slotsPerMedication,
      );
      debugPrint('[MedScreen] Toggled OFF — cancelled alarms for '
          '${medication.name} (index=$index)');
    } else {
      // Toggled ON → reschedule alarms from saved times
      for (int j = 0; j < medication.times.length; j++) {
        await NotificationService.instance.scheduleMedicationAlarm(
          id:        index * _slotsPerMedication + j,
          medName:   medication.name,
          dosage:    medication.dosage,
          emoji:     medication.emoji,
          time:      medication.times[j],
          childName: childName,
        );
      }
      debugPrint('[MedScreen] Toggled ON — rescheduled alarms for '
          '${medication.name} (index=$index)');
    }
  }

  // ── Delete medication ─────────────────────────────────────────────────────
  // ✅ FIX: Cancel ALL alarms before removing the medication from the list.
  // Without this, the AlarmManager kept firing notifications for a medication
  // that no longer exists in the app.
  Future<void> _deleteMedication(
      BuildContext context, MedicationProvider med, int index) async {
    final medication = med.medications[index];

    // 1. Cancel all notification slots for this medication index
    await NotificationService.instance.cancelAllAlarmsForMedication(
      index,
      maxSlots: _slotsPerMedication,
    );
    debugPrint('[MedScreen] Cancelled alarms for deleted medication: '
        '${medication.name} (index=$index)');

    // 2. Remove from provider/persistence
    med.removeMedication(index);

    // 3. After deletion the indices of all medications after this one shift
    //    down by 1. We need to reschedule them under their new indices so
    //    that future cancel calls use the correct IDs.
    //
    //    Example: medications = [A(0), B(1), C(2)]. Delete B(1).
    //    After deletion: [A(0), C(1)]. C's alarms were scheduled under
    //    index 2 (IDs 200–299). Now C is at index 1 — its future cancel
    //    call would target IDs 100–199 (already empty), leaving the old
    //    IDs 200–299 as stale alarms.
    //
    //    Fix: cancel + reschedule every medication that was AFTER the
    //    deleted one so their alarm IDs match their new indices.
    final child     = context.read<ChildProvider>().child;
    final childName = child?.name ?? 'your child';

    for (int i = index; i < med.medications.length; i++) {
      // Cancel old IDs (were at i+1 before deletion)
      await NotificationService.instance.cancelAllAlarmsForMedication(
        i + 1,
        maxSlots: _slotsPerMedication,
      );
      // Reschedule under new index i
      final m = med.medications[i];
      if (m.isActive) {
        for (int j = 0; j < m.times.length; j++) {
          await NotificationService.instance.scheduleMedicationAlarm(
            id:        i * _slotsPerMedication + j,
            medName:   m.name,
            dosage:    m.dosage,
            emoji:     m.emoji,
            time:      m.times[j],
            childName: childName,
          );
        }
        debugPrint('[MedScreen] Re-indexed alarms: ${m.name} '
            'index ${i + 1} → $i');
      }
    }
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() => Consumer<MedicationProvider>(
    builder: (_, med, __) => Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFF7043), Color(0xFFFFAB91)],
          begin: Alignment.topLeft,
          end:   Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('💊', style: TextStyle(fontSize: 28)),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Medications',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Nunito')),
                  Text('Daily supplement tracker',
                      style: TextStyle(color: Colors.white70,
                          fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Stack(alignment: Alignment.center, children: [
              SizedBox(
                width: 52, height: 52,
                child: CircularProgressIndicator(
                  value:           med.progressToday,
                  strokeWidth:     5,
                  backgroundColor: Colors.white30,
                  valueColor:
                  const AlwaysStoppedAnimation(Colors.white),
                ),
              ),
              Text(
                '${(med.progressToday * 100).round()}%',
                style: const TextStyle(
                    color:      Colors.white,
                    fontSize:   12,
                    fontWeight: FontWeight.w700),
              ),
            ]),
          ]),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8, runSpacing: 6,
            children: [
              _headerChip('⏰ ${med.nextMedicationTime}'),
              _headerChip('✅ ${med.takenToday} done'),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _headerChip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color:        Colors.white.withOpacity(0.2),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text,
        style: const TextStyle(
            color:      Colors.white,
            fontSize:   12,
            fontWeight: FontWeight.w600)),
  );

  // ── Missed Warning ────────────────────────────────────────────────────────
  Widget _buildMissedWarning(MedicationProvider med) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color:        AppColors.error.withOpacity(0.08),
      borderRadius: BorderRadius.circular(14),
      border:       Border.all(color: AppColors.error.withOpacity(0.3)),
    ),
    child: Row(children: [
      const Text('⚠️', style: TextStyle(fontSize: 20)),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          '${med.missedMedicationsToday.length} medication(s) missed '
              'today: ${med.missedMedicationsToday.map((m) => m.name).join(', ')}',
          style: const TextStyle(
              color:      AppColors.error,
              fontSize:   13,
              fontWeight: FontWeight.w600),
        ),
      ),
    ]),
  );

  // ── Next Medication Card ──────────────────────────────────────────────────
  Widget _buildNextMedCard(MedicationProvider med) {
    final next = med.nextMedication!;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFF7043), Color(0xFFFFAB91)],
          begin: Alignment.topLeft,
          end:   Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(
            color:      AppColors.accent.withOpacity(0.3),
            blurRadius: 16,
            offset:     const Offset(0, 6))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(next.emoji, style: const TextStyle(fontSize: 36)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Next Up',
                    style: TextStyle(
                        color:      Colors.white70,
                        fontSize:   12,
                        fontWeight: FontWeight.w500)),
                Text(next.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color:      Colors.white,
                        fontSize:   16,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Nunito')),
                const SizedBox(height: 4),
                Text('${next.dosage} • ${med.nextMedicationTime}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {
              final idx = med.medications.indexOf(next);
              if (idx != -1) med.markMedicationTaken(idx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.accent,
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Give Now',
                style: TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  // ── Empty State ───────────────────────────────────────────────────────────
  Widget _buildEmptyState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(children: [
        const Text('💊', style: TextStyle(fontSize: 64)),
        const SizedBox(height: 16),
        const Text('No Medications',
            style: TextStyle(
                fontSize:   18,
                fontWeight: FontWeight.w700,
                color:      AppColors.textPrimary)),
        const SizedBox(height: 8),
        const Text('Tap + to add medications for your child',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () => _showAddMedicationSheet(context),
          style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent),
          child: const Text('Add Medication',
              style: TextStyle(color: Colors.white)),
        ),
      ]),
    ),
  );

  // ── Section Header ────────────────────────────────────────────────────────
  Widget _sectionHeader(String title, String subtitle) => Row(
    children: [
      Expanded(
        child: Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize:   15,
                color:      AppColors.textPrimary,
                fontFamily: 'Nunito')),
      ),
      const SizedBox(width: 8),
      Text(subtitle,
          style: const TextStyle(
              color:      AppColors.textSecondary,
              fontSize:   12,
              fontWeight: FontWeight.w500)),
    ],
  );

  // ── Confirm Delete Dialog ─────────────────────────────────────────────────
  void _confirmDelete(
      BuildContext context, MedicationProvider med, int index) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('Remove Medication?'),
        content: Text(
            'Remove ${med.medications[index].name} from the list? '
                'All its alarms will also be cancelled.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              // ✅ FIX: _deleteMedication cancels alarms AND re-indexes
              // remaining medications so their alarm IDs stay correct.
              await _deleteMedication(context, med, index);
            },
            child: const Text('Remove',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  // ── Add Medication Bottom Sheet ───────────────────────────────────────────
  // ✅ FIX: After adding a medication, immediately schedule its default alarm
  // (08:00) so the user gets an alarm even before opening the time picker.
  void _showAddMedicationSheet(BuildContext context) {
    final nameCtrl   = TextEditingController();
    final dosageCtrl = TextEditingController();
    final notesCtrl  = TextEditingController();
    String selectedType  = 'tablet';
    String selectedEmoji = '💊';
    final selectedTimes  = <String>['08:00'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Container(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius:
            BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const Text('Add Medication',
                      style: TextStyle(
                          fontSize:   18,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Nunito')),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameCtrl,
                    decoration: _inputDecoration(
                        'Medication name',
                        Icons.medication_rounded),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: dosageCtrl,
                    decoration: _inputDecoration(
                        'Dosage (e.g. 400 IU)',
                        Icons.calculate_outlined),
                  ),
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Type:',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8, runSpacing: 8,
                        children: ['tablet', 'syrup', 'drops']
                            .map((t) => GestureDetector(
                          onTap: () => setS(() {
                            selectedType  = t;
                            selectedEmoji = t == 'tablet'
                                ? '💊'
                                : t == 'syrup'
                                ? '🧴'
                                : '💧';
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: selectedType == t
                                  ? AppColors.accent
                                  .withOpacity(0.1)
                                  : Colors.grey.shade100,
                              borderRadius:
                              BorderRadius.circular(10),
                              border: Border.all(
                                color: selectedType == t
                                    ? AppColors.accent
                                    : Colors.transparent,
                              ),
                            ),
                            child: Text(
                              t == 'tablet'
                                  ? '💊 Tablet'
                                  : t == 'syrup'
                                  ? '🧴 Syrup'
                                  : '💧 Drops',
                              style: TextStyle(
                                  fontSize:   12,
                                  fontWeight: FontWeight.w600,
                                  color: selectedType == t
                                      ? AppColors.accent
                                      : AppColors.textSecondary),
                            ),
                          ),
                        ))
                            .toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    decoration: _inputDecoration(
                        'Notes (optional)', Icons.note_outlined),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (nameCtrl.text.trim().isEmpty ||
                            dosageCtrl.text.trim().isEmpty) return;

                        final medProvider =
                        context.read<MedicationProvider>();
                        final child =
                            context.read<ChildProvider>().child;
                        final childName = child?.name ?? 'your child';

                        final newMed = MedicationModel(
                          name:      nameCtrl.text.trim(),
                          dosage:    dosageCtrl.text.trim(),
                          frequency: 'daily',
                          times:     List<String>.from(selectedTimes),
                          type:      selectedType,
                          emoji:     selectedEmoji,
                          notes: notesCtrl.text.trim().isNotEmpty
                              ? notesCtrl.text.trim()
                              : null,
                          startDate: DateTime.now(),
                        );

                        medProvider.addMedication(newMed);

                        // ✅ FIX: Schedule the default alarm (08:00) immediately
                        // on add so the medication rings even before the user
                        // customises the time via the time picker.
                        // New medication index = length - 1 after adding.
                        final newIndex =
                            medProvider.medications.length - 1;
                        for (int j = 0;
                        j < selectedTimes.length;
                        j++) {
                          await NotificationService.instance
                              .scheduleMedicationAlarm(
                            id: newIndex * _slotsPerMedication + j,
                            medName:   newMed.name,
                            dosage:    newMed.dosage,
                            emoji:     newMed.emoji,
                            time:      selectedTimes[j],
                            childName: childName,
                          );
                        }
                        debugPrint('[MedScreen] Auto-scheduled default alarm '
                            'for ${newMed.name} at ${selectedTimes.join(', ')}');

                        if (context.mounted) Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        padding:
                        const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Add Medication',
                          style: TextStyle(
                              color:      Colors.white,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) =>
      InputDecoration(
        hintText:   hint,
        prefixIcon: Icon(icon, color: AppColors.accent),
        filled:     true,
        fillColor:  Colors.grey.shade50,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
            const BorderSide(color: AppColors.accent, width: 2)),
      );
}

// ── Medication Card ────────────────────────────────────────────────────────
class _MedicationCard extends StatelessWidget {
  final MedicationModel med;
  final int             index;
  final VoidCallback    onTake;
  final VoidCallback    onToggle;
  final VoidCallback    onDelete;
  final VoidCallback    onAlarm;

  const _MedicationCard({
    required this.med,
    required this.index,
    required this.onTake,
    required this.onToggle,
    required this.onDelete,
    required this.onAlarm,
  });

  @override
  Widget build(BuildContext context) {
    final isTaken = med.isTakenToday;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isTaken
            ? AppColors.success.withOpacity(0.05)
            : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isTaken
              ? AppColors.success.withOpacity(0.3)
              : Colors.grey.shade200,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              // Emoji container
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  color:        AppColors.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                    child: Text(med.emoji,
                        style: const TextStyle(fontSize: 26))),
              ),
              const SizedBox(width: 12),

              // Info section
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(med.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize:   15,
                                color:      AppColors.textPrimary)),
                      ),
                      if (isTaken) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.success.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('✅ Done',
                              style: TextStyle(
                                  fontSize:   10,
                                  color:      AppColors.success,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ]),
                    const SizedBox(height: 3),
                    Text('${med.dosage} • ${med.type}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12,
                            color:    AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6, runSpacing: 4,
                      children: med.times
                          .map((t) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('⏰ $t',
                            style: const TextStyle(
                                fontSize:   11,
                                color:      AppColors.accent,
                                fontWeight: FontWeight.w600)),
                      ))
                          .toList(),
                    ),
                  ],
                ),
              ),

              // Active toggle
              Switch(
                value:       med.isActive,
                onChanged:   (_) => onToggle(),
                activeColor: AppColors.accent,
              ),
            ]),
          ),

          // Notes row
          if (med.notes != null && med.notes!.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(18)),
              ),
              child: Text('💡 ${med.notes}',
                  style: const TextStyle(
                      fontSize:   12,
                      color:      AppColors.textSecondary,
                      fontStyle:  FontStyle.italic)),
            ),

          // Action buttons — only shown when active and not yet taken today
          if (med.isActive && !isTaken)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Row(children: [
                // Mark as given
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onTake,
                    icon: const Icon(Icons.check_rounded,
                        size: 16, color: Colors.white),
                    label: const Text('Mark as Given',
                        style: TextStyle(
                            color:      Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize:   13)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding:
                      const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Set alarm time
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.accent.withOpacity(0.3)),
                  ),
                  child: IconButton(
                    onPressed: onAlarm,
                    icon: const Icon(Icons.alarm_rounded,
                        color: AppColors.accent, size: 22),
                    tooltip: 'Set Alarm',
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(
                        minWidth: 40, minHeight: 40),
                  ),
                ),
                const SizedBox(width: 8),

                // Delete
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.error),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}