import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_constants.dart';

class CaregiverSettingsScreen extends StatefulWidget {
  const CaregiverSettingsScreen({super.key});
  @override
  State<CaregiverSettingsScreen> createState() => _CaregiverSettingsScreenState();
}

class _CaregiverSettingsScreenState extends State<CaregiverSettingsScreen> {
  List<Map<String, dynamic>> _caregivers = [];
  bool _requireConfirmForMeds  = true;
  bool _shareProgressWithAll   = false;
  bool _notifyAllCaregivers    = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('caregivers');
    if (saved != null) {
      setState(() => _caregivers = List<Map<String, dynamic>>.from(jsonDecode(saved) as List));
    }
    setState(() {
      _requireConfirmForMeds = prefs.getBool('require_confirm_meds') ?? true;
      _shareProgressWithAll  = prefs.getBool('share_progress_all')  ?? false;
      _notifyAllCaregivers   = prefs.getBool('notify_all_caregivers') ?? true;
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('caregivers', jsonEncode(_caregivers));
    await prefs.setBool('require_confirm_meds',  _requireConfirmForMeds);
    await prefs.setBool('share_progress_all',     _shareProgressWithAll);
    await prefs.setBool('notify_all_caregivers',  _notifyAllCaregivers);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('✅ Settings saved!'), backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
  }

  void _addCaregiver() {
    final nameCtrl  = TextEditingController();
    final emailCtrl = TextEditingController();
    String role = 'Parent';
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(builder: (ctx, setS) => Container(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Add Caregiver', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
          const SizedBox(height: 16),
          TextField(controller: nameCtrl, decoration: _inputDeco('Full name', Icons.person_rounded)),
          const SizedBox(height: 10),
          TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: _inputDeco('Email address', Icons.email_rounded)),
          const SizedBox(height: 10),
          const Text('Role:', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: ['Parent', 'Grandparent', 'Therapist', 'Teacher', 'Nurse', 'Other'].map((r) =>
              GestureDetector(onTap: () => setS(() => role = r), child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: role == r ? const Color(0xFF2196F3).withOpacity(0.1) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: role == r ? const Color(0xFF2196F3) : Colors.transparent),
                ),
                child: Text(r, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: role == r ? const Color(0xFF2196F3) : AppColors.textSecondary)),
              ))).toList()),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty) return;
              setState(() => _caregivers.add({'name': nameCtrl.text.trim(), 'email': emailCtrl.text.trim(), 'role': role, 'active': true}));
              _savePrefs();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2196F3), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(vertical: 14)),
            child: const Text('Add Caregiver', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          )),
        ])),
      )),
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) => InputDecoration(
      hintText: hint, prefixIcon: Icon(icon, color: const Color(0xFF2196F3)),
      filled: true, fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
      focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: Color(0xFF2196F3), width: 2)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF2196F3), elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Caregiver Settings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
        actions: [
          TextButton(onPressed: _savePrefs, child: const Text('Save', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15))),
          IconButton(icon: const Icon(Icons.add_rounded, color: Colors.white, size: 28), onPressed: _addCaregiver),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _section('👨‍👩‍👧 Caregivers (${_caregivers.length})'),
        if (_caregivers.isEmpty)
          Container(padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: AppColors.cardShadow),
              child: Column(children: [
                const Text('👨‍👩‍👧', style: TextStyle(fontSize: 40)),
                const SizedBox(height: 8),
                const Text('No caregivers added yet', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 6),
                const Text('Add family members or therapists who care for your child', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                const SizedBox(height: 14),
                ElevatedButton.icon(onPressed: _addCaregiver, icon: const Icon(Icons.add_rounded, color: Colors.white),
                    label: const Text('Add Caregiver', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2196F3), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
              ]))
        else
          ..._caregivers.asMap().entries.map((e) {
            final c = e.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
              child: Row(children: [
                Container(width: 46, height: 46,
                    decoration: BoxDecoration(color: const Color(0xFF2196F3).withOpacity(0.1), shape: BoxShape.circle),
                    child: Center(child: Text((c['name'] as String).isNotEmpty ? (c['name'] as String)[0].toUpperCase() : '?',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF2196F3))))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  Text(c['role'] as String, style: const TextStyle(fontSize: 12, color: Color(0xFF2196F3), fontWeight: FontWeight.w600)),
                  Text(c['email'] as String, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ])),
                Switch(value: c['active'] as bool? ?? true,
                    onChanged: (v) { setState(() => _caregivers[e.key]['active'] = v); _savePrefs(); },
                    activeColor: const Color(0xFF2196F3)),
                IconButton(icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                    onPressed: () { setState(() => _caregivers.removeAt(e.key)); _savePrefs(); }),
              ]),
            );
          }),

        const SizedBox(height: 16),
        _section('🔐 Permissions'),
        _switchTile('✅', 'Require Confirmation for Medications', 'Secondary caregivers must confirm before marking meds as given', _requireConfirmForMeds, (v) => setState(() => _requireConfirmForMeds = v)),
        _switchTile('📊', 'Share Progress with All Caregivers', 'All caregivers can see meal and medication progress', _shareProgressWithAll, (v) => setState(() => _shareProgressWithAll = v)),
        _switchTile('🔔', 'Notify All Caregivers', 'Send notifications to all active caregivers', _notifyAllCaregivers, (v) => setState(() => _notifyAllCaregivers = v)),
        const SizedBox(height: 80),
      ]),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 4),
    child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
  );

  Widget _switchTile(String emoji, String title, String subtitle, bool value, ValueChanged<bool> onChanged) =>
      Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
          child: Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ])),
            Switch(value: value, onChanged: onChanged, activeColor: const Color(0xFF2196F3)),
          ]));
}
