import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/medication_provider.dart';
import '../../providers/child_provider.dart';
import '../../services/notification_service.dart';

class MedicationTimePickerScreen extends StatefulWidget {
  final int          medicationIndex;
  final String       medicationName;
  final String       medicationEmoji;
  final String       dosage;
  final List<String> currentTimes;

  const MedicationTimePickerScreen({
    super.key,
    required this.medicationIndex,
    required this.medicationName,
    required this.medicationEmoji,
    required this.dosage,
    required this.currentTimes,
  });

  @override
  State<MedicationTimePickerScreen> createState() =>
      _MedicationTimePickerScreenState();
}

class _MedicationTimePickerScreenState
    extends State<MedicationTimePickerScreen> {
  late List<String> _selectedTimes;
  bool _isSaving = false;

  // ✅ FIX: Max slots per medication must match the multiplier below.
  // Using 100 means medication 0 → IDs 0–99, medication 1 → IDs 100–199, etc.
  // With the old multiplier of 10, medication 1 slot 0 (ID=10) collided with
  // medication 0 slot 10 (ID=10), silently overwriting each other.
  static const int _maxSlotsPerMedication = 100;

  final List<Map<String, String>> _presets = [
    {'label': 'Morning',   'time': '08:00', 'icon': '🌅'},
    {'label': 'Noon',      'time': '12:00', 'icon': '☀️'},
    {'label': 'Afternoon', 'time': '14:00', 'icon': '🌤️'},
    {'label': 'Evening',   'time': '18:00', 'icon': '🌆'},
    {'label': 'Night',     'time': '20:00', 'icon': '🌙'},
    {'label': 'Bedtime',   'time': '22:00', 'icon': '💤'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedTimes = List<String>.from(widget.currentTimes);
  }

  String _formatTime(String time) {
    try {
      final parts  = time.split(':');
      final hour   = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final period = hour >= 12 ? 'PM' : 'AM';
      final h      = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '${h.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')} $period';
    } catch (_) {
      return time;
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary:   AppColors.accent,
            onPrimary: Colors.white,
            surface:   Colors.white,
          ),
          timePickerTheme: TimePickerThemeData(
            backgroundColor: Colors.white,
            hourMinuteShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            dayPeriodShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      final formatted =
          '${picked.hour.toString().padLeft(2, '0')}:'
          '${picked.minute.toString().padLeft(2, '0')}';
      if (!_selectedTimes.contains(formatted)) {
        setState(() {
          _selectedTimes.add(formatted);
          _selectedTimes.sort();
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('$formatted is already added'),
            backgroundColor: AppColors.warning,
            behavior: SnackBarBehavior.floating,
          ));
        }
      }
    }
  }

  void _removeTime(String time) {
    if (_selectedTimes.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('At least one time is required'),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    setState(() => _selectedTimes.remove(time));
  }

  void _togglePreset(String time) {
    setState(() {
      if (_selectedTimes.contains(time)) {
        if (_selectedTimes.length > 1) _selectedTimes.remove(time);
      } else {
        _selectedTimes.add(time);
        _selectedTimes.sort();
      }
    });
  }

  Future<void> _saveAlarms() async {
    if (_selectedTimes.isEmpty) return;

    // ✅ Guard: prevent saving more times than our ID space allows
    if (_selectedTimes.length > _maxSlotsPerMedication) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Maximum 100 alarm times per medication'),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    setState(() => _isSaving = true);

    try {
      // 1. Save times to provider
      await context.read<MedicationProvider>().updateMedicationTimes(
        widget.medicationIndex,
        _selectedTimes,
      );

      // 2. Get child name
      final child     = context.read<ChildProvider>().child;
      final childName = child?.name ?? 'your child';

      // 3. ✅ FIX: Cancel ALL previous alarm slots for this medication.
      //    Pass _maxSlotsPerMedication so the cancel loop covers every possible
      //    slot that could have been scheduled (matches the multiplier below).
      await NotificationService.instance.cancelAllAlarmsForMedication(
        widget.medicationIndex,
        maxSlots: _maxSlotsPerMedication,
      );

      // 4. Schedule new alarm for each selected time
      for (int j = 0; j < _selectedTimes.length; j++) {
        // ✅ FIX: Use * 100 instead of * 10 to prevent ID collisions between
        // medications. Old formula (index * 10 + j): medication 1 slot 0 = ID 10,
        // medication 0 slot 10 = ID 10 → silent overwrite.
        // New formula (index * 100 + j): safe up to 99 time slots per medication.
        final alarmId = widget.medicationIndex * _maxSlotsPerMedication + j;

        await NotificationService.instance.scheduleMedicationAlarm(
          id:        alarmId,
          medName:   widget.medicationName,
          dosage:    widget.dosage,
          emoji:     widget.medicationEmoji,
          time:      _selectedTimes[j],
          childName: childName,
        );
        debugPrint('[AlarmFix] Scheduled: ${widget.medicationName} '
            'at ${_selectedTimes[j]} (id=$alarmId) ✅');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            const Text('✅ ', style: TextStyle(fontSize: 18)),
            Expanded(child: Text(
              'Alarm set for ${widget.medicationName}! '
                  '${_selectedTimes.map(_formatTime).join(', ')}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            )),
          ]),
          backgroundColor: AppColors.success,
          behavior:        SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
        ));
        Navigator.pop(context, _selectedTimes);
      }
    } catch (e) {
      debugPrint('[AlarmFix] Error saving alarms: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error saving alarm: $e'),
          backgroundColor: AppColors.error,
          behavior:        SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.accent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Set Alarm Times',
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontFamily: 'Nunito')),
      ),
      body: Column(children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSelectedTimes(),
                  const SizedBox(height: 24),
                  _buildPresets(),
                  const SizedBox(height: 24),
                  _buildAddCustomTime(),
                  const SizedBox(height: 24),
                  _buildAlarmInfoCard(),
                  const SizedBox(height: 100),
                ]),
          ),
        ),
      ]),
      bottomNavigationBar: _buildSaveButton(),
    );
  }

  Widget _buildHeader() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFFFF7043), Color(0xFFFFAB91)],
        begin: Alignment.topLeft,
        end:   Alignment.bottomRight,
      ),
    ),
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
    child: Row(children: [
      Container(
        width: 60, height: 60,
        decoration: BoxDecoration(
          color:        Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(child: Text(widget.medicationEmoji,
            style: const TextStyle(fontSize: 30))),
      ),
      const SizedBox(width: 14),
      Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.medicationName,
                style: const TextStyle(
                    color: Colors.white, fontSize: 18,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Nunito')),
            const SizedBox(height: 2),
            Text(widget.dosage,
                style: const TextStyle(
                    color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color:        Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                  '${_selectedTimes.length} alarm'
                      '${_selectedTimes.length != 1 ? 's' : ''} set',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
          ])),
    ]),
  );

  Widget _buildSelectedTimes() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        const Text('⏰', style: TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        const Text('Active Alarms',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                fontFamily: 'Nunito')),
        const Spacer(),
        Text('${_selectedTimes.length} set',
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12)),
      ]),
      const SizedBox(height: 12),
      if (_selectedTimes.isEmpty)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color:        Colors.grey.shade100,
            borderRadius: BorderRadius.circular(16),
            border:       Border.all(color: Colors.grey.shade200),
          ),
          child: const Center(child: Text('No alarms set. Add times below.',
              style: TextStyle(color: AppColors.textSecondary))),
        )
      else
        ...List.generate(_selectedTimes.length, (i) {
          final time = _selectedTimes[i];
          return _AlarmTimeCard(
            time:          time,
            formattedTime: _formatTime(time),
            index:         i,
            onDelete:      () => _removeTime(time),
          ).animate()
              .fadeIn(delay: Duration(milliseconds: i * 60))
              .slideX(begin: -0.05);
        }),
    ],
  );

  Widget _buildPresets() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Row(children: [
        Text('⚡', style: TextStyle(fontSize: 18)),
        SizedBox(width: 8),
        Text('Quick Presets',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                fontFamily: 'Nunito')),
      ]),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount:   3,
        shrinkWrap:       true,
        physics:          const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing:  10,
        childAspectRatio: 1.3,
        children: _presets.map((preset) {
          final isSelected = _selectedTimes.contains(preset['time']!);
          return GestureDetector(
            onTap: () => _togglePreset(preset['time']!),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.accent.withOpacity(0.12)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? AppColors.accent : Colors.grey.shade200,
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: isSelected
                    ? [BoxShadow(
                    color:      AppColors.accent.withOpacity(0.15),
                    blurRadius: 8,
                    offset:     const Offset(0, 3))]
                    : AppColors.cardShadow,
              ),
              child: Center(child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(preset['icon']!,
                        style: const TextStyle(fontSize: 18)),
                    const SizedBox(height: 2),
                    Text(preset['label']!,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? AppColors.accent
                                : AppColors.textPrimary)),
                    Text(_formatTime(preset['time']!),
                        style: TextStyle(
                            fontSize: 10,
                            color: isSelected
                                ? AppColors.accent
                                : AppColors.textSecondary)),
                  ])),
            ),
          );
        }).toList(),
      ),
    ],
  );

  Widget _buildAddCustomTime() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Row(children: [
        Text('🕐', style: TextStyle(fontSize: 18)),
        SizedBox(width: 8),
        Text('Custom Time',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                fontFamily: 'Nunito')),
      ]),
      const SizedBox(height: 12),
      GestureDetector(
        onTap: _pickTime,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color:        Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: AppColors.accent.withOpacity(0.3), width: 1.5),
            boxShadow: AppColors.cardShadow,
          ),
          child: Row(children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color:        AppColors.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add_alarm_rounded,
                  color: AppColors.accent, size: 26),
            ),
            const SizedBox(width: 14),
            const Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Add Custom Time',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          fontSize: 14)),
                  SizedBox(height: 2),
                  Text('Tap to open time picker',
                      style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12)),
                ])),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.accent),
          ]),
        ),
      ),
    ],
  );

  Widget _buildAlarmInfoCard() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color:        const Color(0xFFFFF3E0),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
          color: const Color(0xFFFFCC02).withOpacity(0.5)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Text('🔔', style: TextStyle(fontSize: 18)),
          SizedBox(width: 8),
          Text('How Alarms Work',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'Nunito')),
        ]),
        const SizedBox(height: 10),
        _infoRow('⏰ 10 min before', 'Gentle reminder notification'),
        _infoRow('🚨 At alarm time',  'Full-screen alarm with sound'),
        _infoRow('⚠️ 30 min after',   'Escalating missed alert'),
        _infoRow('📅 Weekly',         'Progress summary every Sunday'),
      ],
    ),
  );

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(children: [
      SizedBox(width: 130, child: Text(label,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary))),
      Expanded(child: Text(value,
          style: const TextStyle(
              fontSize: 12, color: AppColors.textSecondary))),
    ]),
  );

  Widget _buildSaveButton() => Container(
    padding: EdgeInsets.fromLTRB(
        16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
    decoration: BoxDecoration(
      color: Colors.white,
      boxShadow: [BoxShadow(
          color:      Colors.black.withOpacity(0.08),
          blurRadius: 16,
          offset:     const Offset(0, -4))],
    ),
    child: ElevatedButton(
      onPressed: _isSaving || _selectedTimes.isEmpty ? null : _saveAlarms,
      style: ElevatedButton.styleFrom(
        backgroundColor:         AppColors.accent,
        disabledBackgroundColor: Colors.grey.shade300,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        padding:   const EdgeInsets.symmetric(vertical: 16),
        elevation: 0,
      ),
      child: _isSaving
          ? const SizedBox(height: 22, width: 22,
          child: CircularProgressIndicator(
              color: Colors.white, strokeWidth: 2.5))
          : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.alarm_on_rounded,
            color: Colors.white, size: 20),
        const SizedBox(width: 8),
        Text(
          'Save ${_selectedTimes.length} '
              'Alarm${_selectedTimes.length != 1 ? 's' : ''}',
          style: const TextStyle(
              color:      Colors.white,
              fontWeight: FontWeight.w800,
              fontSize:   16,
              fontFamily: 'Nunito'),
        ),
      ]),
    ),
  );
}

// ── Alarm Time Card ────────────────────────────────────────────────────────
class _AlarmTimeCard extends StatelessWidget {
  final String       time;
  final String       formattedTime;
  final int          index;
  final VoidCallback onDelete;

  const _AlarmTimeCard({
    required this.time,
    required this.formattedTime,
    required this.index,
    required this.onDelete,
  });

  String _getTimeIcon(String t) {
    try {
      final hour = int.parse(t.split(':')[0]);
      if (hour >= 5  && hour < 12) return '🌅';
      if (hour >= 12 && hour < 14) return '☀️';
      if (hour >= 14 && hour < 18) return '🌤️';
      if (hour >= 18 && hour < 21) return '🌆';
      return '🌙';
    } catch (_) { return '⏰'; }
  }

  String _getTimeLabel(String t) {
    try {
      final hour = int.parse(t.split(':')[0]);
      if (hour >= 5  && hour < 12) return 'Morning';
      if (hour >= 12 && hour < 14) return 'Noon';
      if (hour >= 14 && hour < 18) return 'Afternoon';
      if (hour >= 18 && hour < 21) return 'Evening';
      return 'Night';
    } catch (_) { return 'Custom'; }
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color:        Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.accent.withOpacity(0.2)),
      boxShadow:    AppColors.cardShadow,
    ),
    child: Row(children: [
      Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
          color:        AppColors.accent.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(child: Text(_getTimeIcon(time),
            style: const TextStyle(fontSize: 22))),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(formattedTime,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontFamily: 'Nunito')),
            Text(_getTimeLabel(time),
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
          ])),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color:        AppColors.success.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(children: [
          Icon(Icons.alarm_on_rounded, color: AppColors.success, size: 14),
          SizedBox(width: 4),
          Text('Active',
              style: TextStyle(
                  color:      AppColors.success,
                  fontSize:   11,
                  fontWeight: FontWeight.w700)),
        ]),
      ),
      const SizedBox(width: 8),
      GestureDetector(
        onTap: onDelete,
        child: Container(
          width: 32, height: 32,
          decoration: BoxDecoration(
            color:        AppColors.error.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.close_rounded,
              color: AppColors.error, size: 18),
        ),
      ),
    ]),
  );
}