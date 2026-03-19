import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_constants.dart';

class AppearanceSettingsScreen extends StatefulWidget {
  const AppearanceSettingsScreen({super.key});
  @override
  State<AppearanceSettingsScreen> createState() => _AppearanceSettingsScreenState();
}

class _AppearanceSettingsScreenState extends State<AppearanceSettingsScreen> {
  String _fontSize     = 'medium';
  bool   _compactMode  = false;
  bool   _showEmojis   = true;
  bool   _animations   = true;
  String _language     = 'English';

  final List<Map<String, String>> _languages = [
    {'name': 'English',    'flag': '🇺🇸'},
    {'name': 'Hindi',      'flag': '🇮🇳'},
    {'name': 'Telugu',     'flag': '🇮🇳'},
    {'name': 'Tamil',      'flag': '🇮🇳'},
    {'name': 'Kannada',    'flag': '🇮🇳'},
    {'name': 'Malayalam',  'flag': '🇮🇳'},
  ];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _fontSize    = prefs.getString('font_size')  ?? 'medium';
      _compactMode = prefs.getBool('compact_mode') ?? false;
      _showEmojis  = prefs.getBool('show_emojis')  ?? true;
      _animations  = prefs.getBool('animations')   ?? true;
      _language    = prefs.getString('language')   ?? 'English';
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('font_size',    _fontSize);
    await prefs.setBool('compact_mode',   _compactMode);
    await prefs.setBool('show_emojis',    _showEmojis);
    await prefs.setBool('animations',     _animations);
    await prefs.setString('language',     _language);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('✅ Appearance settings saved!'),
            backgroundColor: AppColors.success, behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C27B0), elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Appearance', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
        actions: [TextButton(onPressed: _save, child: const Text('Save', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)))],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _section('📝 Text Size'),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Font Size', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(children: ['small', 'medium', 'large'].map((s) => Expanded(child: GestureDetector(
              onTap: () => setState(() => _fontSize = s),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _fontSize == s ? const Color(0xFF9C27B0) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(s[0].toUpperCase() + s.substring(1), textAlign: TextAlign.center,
                    style: TextStyle(fontSize: s == 'small' ? 11 : s == 'large' ? 15 : 13,
                        fontWeight: FontWeight.w700, color: _fontSize == s ? Colors.white : AppColors.textSecondary)),
              ),
            ))).toList()),
          ]),
        ),

        const SizedBox(height: 16),
        _section('⚙️ Display Options'),
        _switchTile('📱', 'Compact Mode', 'Smaller cards and tighter spacing', _compactMode, (v) => setState(() => _compactMode = v)),
        _switchTile('😊', 'Show Emojis', 'Display emojis in the interface', _showEmojis, (v) => setState(() => _showEmojis = v)),
        _switchTile('✨', 'Animations', 'Enable smooth animations and transitions', _animations, (v) => setState(() => _animations = v)),

        const SizedBox(height: 16),
        _section('🌍 Language'),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
          child: Column(children: _languages.map((lang) => RadioListTile<String>(
            value: lang['name']!,
            groupValue: _language,
            onChanged: (v) => setState(() => _language = v!),
            title: Row(children: [
              Text(lang['flag']!, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Text(lang['name']!, style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
            activeColor: const Color(0xFF9C27B0),
            dense: true,
            contentPadding: EdgeInsets.zero,
          )).toList()),
        ),
        const SizedBox(height: 80),
      ]),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
  );

  Widget _switchTile(String emoji, String title, String subtitle, bool value, ValueChanged<bool> onChanged) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
        child: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ])),
          Switch(value: value, onChanged: onChanged, activeColor: const Color(0xFF9C27B0)),
        ]),
      );
}
