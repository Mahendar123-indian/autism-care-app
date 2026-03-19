import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_constants.dart';

class DataPrivacyScreen extends StatefulWidget {
  const DataPrivacyScreen({super.key});
  @override
  State<DataPrivacyScreen> createState() => _DataPrivacyScreenState();
}

class _DataPrivacyScreenState extends State<DataPrivacyScreen> {
  bool _analyticsEnabled   = true;
  bool _crashReporting     = true;
  bool _autoBackup         = true;
  bool _biometricLock      = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _analyticsEnabled = prefs.getBool('analytics')     ?? true;
      _crashReporting   = prefs.getBool('crash_report')  ?? true;
      _autoBackup       = prefs.getBool('auto_backup')   ?? true;
      _biometricLock    = prefs.getBool('biometric_lock') ?? false;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('analytics',     _analyticsEnabled);
    await prefs.setBool('crash_report',  _crashReporting);
    await prefs.setBool('auto_backup',   _autoBackup);
    await prefs.setBool('biometric_lock', _biometricLock);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('✅ Privacy settings saved!'), backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF607D8B), elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Privacy & Security', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
        actions: [TextButton(onPressed: _save, child: const Text('Save', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)))],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _infoCard(),
        const SizedBox(height: 16),
        _section('🔒 Security'),
        _switchTile('👆', 'Biometric Lock', 'Use fingerprint or face ID to open app', _biometricLock, (v) => setState(() => _biometricLock = v), const Color(0xFF607D8B)),

        const SizedBox(height: 16),
        _section('📊 Data Usage'),
        _switchTile('📈', 'Analytics', 'Help improve AutiCare by sharing anonymous usage data', _analyticsEnabled, (v) => setState(() => _analyticsEnabled = v), const Color(0xFF2196F3)),
        _switchTile('🐛', 'Crash Reporting', 'Automatically report crashes to help fix issues', _crashReporting, (v) => setState(() => _crashReporting = v), const Color(0xFF9C27B0)),

        const SizedBox(height: 16),
        _section('☁️ Backup & Sync'),
        _switchTile('☁️', 'Auto Backup', 'Automatically backup data to cloud', _autoBackup, (v) => setState(() => _autoBackup = v), const Color(0xFF4CAF50)),

        const SizedBox(height: 16),
        _section('📋 Your Rights'),
        _infoTile('📥', 'Download Your Data', 'Get a copy of all your data', () => _showSnack('📥 Data export requested. You will receive an email.')),
        _infoTile('🗑️', 'Delete My Account', 'Permanently delete your account and all data', () => _showDeleteConfirm(context)),
        _infoTile('📄', 'Privacy Policy', 'Read our full privacy policy', () {}),
        _infoTile('📜', 'Terms of Service', 'Read our terms of service', () {}),
        const SizedBox(height: 80),
      ]),
    );
  }

  Widget _infoCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF607D8B).withOpacity(0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF607D8B).withOpacity(0.3))),
    child: const Row(children: [
      Text('🔒', style: TextStyle(fontSize: 22)),
      SizedBox(width: 10),
      Expanded(child: Text('Your child\'s health data is encrypted and stored securely. We never sell your data to third parties.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary))),
    ]),
  );

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
  );

  Widget _switchTile(String emoji, String title, String subtitle, bool value, ValueChanged<bool> onChanged, Color color) =>
      Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
          child: Row(children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: Center(child: Text(emoji, style: const TextStyle(fontSize: 18)))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ])),
            Switch(value: value, onChanged: onChanged, activeColor: color),
          ]));

  Widget _infoTile(String emoji, String title, String subtitle, VoidCallback onTap) =>
      Container(margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
          child: ListTile(
              leading: Text(emoji, style: const TextStyle(fontSize: 22)),
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
              onTap: onTap, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))));

  void _showSnack(String msg) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));

  void _showDeleteConfirm(BuildContext context) => showDialog(context: context, builder: (_) => AlertDialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    title: const Text('⚠️ Delete Account?', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.error)),
    content: const Text('This will permanently delete your account and all child data. This cannot be undone.'),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Delete', style: TextStyle(color: AppColors.error))),
    ],
  ));
}
