import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_constants.dart';
import '../../services/notification_service.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});
  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _mealReminders      = true;
  bool _medicationAlarms   = true;
  bool _moodCheckins       = true;
  bool _weeklySummary      = true;
  bool _missedAlerts       = true;
  bool _refillAlerts       = true;
  bool _soundEnabled       = true;
  bool _vibrationEnabled   = true;
  String _mealReminderTime = '15';  // minutes before
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _mealReminders    = prefs.getBool('notif_meals')     ?? true;
      _medicationAlarms = prefs.getBool('notif_meds')      ?? true;
      _moodCheckins     = prefs.getBool('notif_mood')      ?? true;
      _weeklySummary    = prefs.getBool('notif_weekly')    ?? true;
      _missedAlerts     = prefs.getBool('notif_missed')    ?? true;
      _refillAlerts     = prefs.getBool('notif_refill')    ?? true;
      _soundEnabled     = prefs.getBool('notif_sound')     ?? true;
      _vibrationEnabled = prefs.getBool('notif_vibration') ?? true;
      _mealReminderTime = prefs.getString('notif_meal_time') ?? '15';
    });
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_meals',     _mealReminders);
    await prefs.setBool('notif_meds',      _medicationAlarms);
    await prefs.setBool('notif_mood',      _moodCheckins);
    await prefs.setBool('notif_weekly',    _weeklySummary);
    await prefs.setBool('notif_missed',    _missedAlerts);
    await prefs.setBool('notif_refill',    _refillAlerts);
    await prefs.setBool('notif_sound',     _soundEnabled);
    await prefs.setBool('notif_vibration', _vibrationEnabled);
    await prefs.setString('notif_meal_time', _mealReminderTime);
    setState(() => _isSaving = false);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('✅ Notification settings saved!'),
            backgroundColor: AppColors.success, behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
  }

  Future<void> _sendTestNotification() async {
    await NotificationService.instance.showInstant(
      title: '🔔 Test Notification',
      body: 'AutiCare notifications are working perfectly! 🌟',
      type: 'general',
    );
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('✅ Test notification sent!'),
            backgroundColor: AppColors.success, behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF7043), elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Notifications & Alarms', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
        actions: [
          if (_isSaving)
            const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
          else
            TextButton(onPressed: _save, child: const Text('Save', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15))),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // Test banner
        _testBanner(),
        const SizedBox(height: 16),

        _section('🔔 Notification Types'),
        _switchTile('🥗', 'Meal Reminders', 'Get reminded before each meal', _mealReminders, (v) => setState(() => _mealReminders = v), const Color(0xFF4CAF50)),
        _switchTile('💊', 'Medication Alarms', 'Full-screen alarm for medications', _medicationAlarms, (v) => setState(() => _medicationAlarms = v), const Color(0xFFFF7043)),
        _switchTile('😊', 'Mood Check-ins', '3x daily mood reminders (9AM, 2PM, 7PM)', _moodCheckins, (v) => setState(() => _moodCheckins = v), const Color(0xFF9C27B0)),
        _switchTile('📊', 'Weekly Summary', 'Sunday 8PM progress report', _weeklySummary, (v) => setState(() => _weeklySummary = v), const Color(0xFF2196F3)),
        _switchTile('⚠️', 'Missed Alerts', 'Alert when meal/med is missed', _missedAlerts, (v) => setState(() => _missedAlerts = v), AppColors.error),
        _switchTile('🔴', 'Refill Alerts', 'Alert when medication stock is low', _refillAlerts, (v) => setState(() => _refillAlerts = v), AppColors.warning),

        const SizedBox(height: 16),
        _section('🔊 Sound & Vibration'),
        _switchTile('🔊', 'Sound', 'Play sound for notifications', _soundEnabled, (v) => setState(() => _soundEnabled = v), const Color(0xFF607D8B)),
        _switchTile('📳', 'Vibration', 'Vibrate for notifications', _vibrationEnabled, (v) => setState(() => _vibrationEnabled = v), const Color(0xFF607D8B)),

        const SizedBox(height: 16),
        _section('⏰ Reminder Timing'),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Meal Reminder — minutes before meal', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 10),
            Row(children: ['5', '10', '15', '30'].map((t) => Expanded(child: GestureDetector(
              onTap: () => setState(() => _mealReminderTime = t),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _mealReminderTime == t ? const Color(0xFFFF7043) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$t min', textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                        color: _mealReminderTime == t ? Colors.white : AppColors.textSecondary)),
              ),
            ))).toList()),
          ]),
        ),

        const SizedBox(height: 20),
        _section('🧪 Test'),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
          child: Row(children: [
            const Text('📱', style: TextStyle(fontSize: 28)),
            const SizedBox(width: 12),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Send Test Notification', style: TextStyle(fontWeight: FontWeight.w700)),
              Text('Check if notifications are working', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ])),
            ElevatedButton(
              onPressed: _sendTestNotification,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF7043), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: const Text('Test', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
        const SizedBox(height: 80),
      ]),
    );
  }

  Widget _testBanner() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFF7043).withOpacity(0.08), borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFFF7043).withOpacity(0.3)),
    ),
    child: const Row(children: [
      Text('🔔', style: TextStyle(fontSize: 22)),
      SizedBox(width: 10),
      Expanded(child: Text('Medication alarms use full-screen alerts that work even when phone is locked. Meal reminders are gentle notifications.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary))),
    ]),
  );

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
  );

  Widget _switchTile(String emoji, String title, String subtitle, bool value,
      ValueChanged<bool> onChanged, Color color) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
        child: Row(children: [
          Container(width: 40, height: 40,
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 18)))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ])),
          Switch(value: value, onChanged: onChanged, activeColor: color),
        ]),
      );
}
