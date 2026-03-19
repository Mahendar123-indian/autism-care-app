import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_constants.dart';

class EmergencyContact {
  final String name, role, phone, email;
  EmergencyContact({required this.name, required this.role, required this.phone, this.email = ''});
  factory EmergencyContact.fromJson(Map<String, dynamic> j) => EmergencyContact(name: j['name'] ?? '', role: j['role'] ?? '', phone: j['phone'] ?? '', email: j['email'] ?? '');
  Map<String, dynamic> toJson() => {'name': name, 'role': role, 'phone': phone, 'email': email};
}

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});
  @override
  State<EmergencyContactsScreen> createState() => _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  List<EmergencyContact> _contacts = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('emergency_contacts');
    if (saved != null) {
      final list = jsonDecode(saved) as List;
      setState(() => _contacts = list.map((e) => EmergencyContact.fromJson(e as Map<String, dynamic>)).toList());
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('emergency_contacts', jsonEncode(_contacts.map((c) => c.toJson()).toList()));
  }

  void _addContact() {
    final nameCtrl  = TextEditingController();
    final roleCtrl  = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Add Emergency Contact', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
          const SizedBox(height: 16),
          _field(nameCtrl,  'Full name *',       Icons.person_rounded),
          const SizedBox(height: 10),
          _field(roleCtrl,  'Role (e.g. Doctor, Therapist) *', Icons.medical_services_rounded),
          const SizedBox(height: 10),
          _field(phoneCtrl, 'Phone number *',     Icons.phone_rounded, TextInputType.phone),
          const SizedBox(height: 10),
          _field(emailCtrl, 'Email (optional)',   Icons.email_rounded, TextInputType.emailAddress),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isEmpty || roleCtrl.text.isEmpty || phoneCtrl.text.isEmpty) return;
              setState(() => _contacts.add(EmergencyContact(name: nameCtrl.text.trim(), role: roleCtrl.text.trim(), phone: phoneCtrl.text.trim(), email: emailCtrl.text.trim())));
              _save();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(vertical: 14)),
            child: const Text('Add Contact', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          )),
        ])),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String hint, IconData icon, [TextInputType? type]) =>
      TextField(controller: ctrl, keyboardType: type,
          decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon, color: AppColors.error),
              filled: true, fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
              focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: AppColors.error, width: 2))));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.error, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Emergency Contacts', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
        actions: [IconButton(icon: const Icon(Icons.add_rounded, color: Colors.white, size: 28), onPressed: _addContact)],
      ),
      body: _contacts.isEmpty
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('🚨', style: TextStyle(fontSize: 56)),
        const SizedBox(height: 12),
        const Text('No emergency contacts yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        const Text('Add your doctor, therapist &\nemergency contacts', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 20),
        ElevatedButton.icon(onPressed: _addContact, icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text('Add Contact', style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
      ]))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _contacts.length,
        itemBuilder: (_, i) {
          final c = _contacts[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: AppColors.cardShadow),
            child: Row(children: [
              Container(width: 48, height: 48,
                  decoration: BoxDecoration(color: AppColors.error.withOpacity(0.1), shape: BoxShape.circle),
                  child: Center(child: Text(c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.error)))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                Text(c.role, style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600)),
                Text(c.phone, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ])),
              IconButton(icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                  onPressed: () { setState(() => _contacts.removeAt(i)); _save(); }),
            ]),
          );
        },
      ),
      floatingActionButton: _contacts.isNotEmpty
          ? FloatingActionButton(onPressed: _addContact, backgroundColor: AppColors.error,
          child: const Icon(Icons.add_rounded, color: Colors.white))
          : null,
    );
  }
}
