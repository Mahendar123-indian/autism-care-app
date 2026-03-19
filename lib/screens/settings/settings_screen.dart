import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/child_provider.dart';
import '../../providers/medication_provider.dart';
import 'notification_settings_screen.dart';
import 'appearance_settings_screen.dart';
import 'data_privacy_screen.dart';
import 'about_screen.dart';
import 'emergency_contacts_screen.dart';
import 'caregiver_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Settings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
      ),
      body: Consumer3<AuthProvider, ChildProvider, MedicationProvider>(
        builder: (_, auth, childProv, med, __) {
          final user  = auth.user;
          final child = childProv.child;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Profile card
              _buildProfileCard(context, user, child).animate().fadeIn(),
              const SizedBox(height: 20),

              // App settings
              _sectionTitle('App Settings'),
              _SettingsTile(emoji: '🔔', title: 'Notifications & Alarms',     subtitle: 'Meal, medication & mood reminders',     color: const Color(0xFFFF7043), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()))),
              _SettingsTile(emoji: '🎨', title: 'Appearance',                 subtitle: 'Theme, colors & display options',       color: const Color(0xFF9C27B0), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AppearanceSettingsScreen()))),
              _SettingsTile(emoji: '👨‍👩‍👧', title: 'Caregiver Settings',        subtitle: 'Manage caregivers & permissions',      color: const Color(0xFF2196F3), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CaregiverSettingsScreen()))),
              _SettingsTile(emoji: '🚨', title: 'Emergency Contacts',          subtitle: 'Doctors, therapists & emergency info',  color: const Color(0xFFE53935), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EmergencyContactsScreen()))),

              const SizedBox(height: 12),
              _sectionTitle('Child & Medical'),
              _SettingsTile(emoji: '👶', title: 'Child Profile',               subtitle: 'Edit child info, weight & conditions',  color: const Color(0xFF4CAF50), onTap: () => Navigator.pushNamed(context, AppRoutes.childSetup)),
              _SettingsTile(emoji: '💊', title: 'Medication Settings',         subtitle: 'Default times, reminders & dosage',     color: const Color(0xFFFF8C69), onTap: () => Navigator.pushNamed(context, AppRoutes.medication)),
              _SettingsTile(emoji: '🥗', title: 'Diet Preferences',            subtitle: 'Allergies, restrictions & preferences',  color: const Color(0xFF7EC8A4), onTap: () => Navigator.pushNamed(context, AppRoutes.diet)),

              const SizedBox(height: 12),
              _sectionTitle('Data & Privacy'),
              _SettingsTile(emoji: '🔒', title: 'Privacy & Security',          subtitle: 'Data usage, backup & security',         color: const Color(0xFF607D8B), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DataPrivacyScreen()))),
              _SettingsTile(emoji: '📤', title: 'Export Data',                 subtitle: 'Export reports as PDF',                 color: const Color(0xFF00BCD4), onTap: () => _showExportDialog(context)),
              _SettingsTile(emoji: '🗑️', title: 'Clear App Data',              subtitle: 'Reset all local data',                  color: AppColors.error, onTap: () => _showClearDataDialog(context)),

              const SizedBox(height: 12),
              _sectionTitle('Support & About'),
              _SettingsTile(emoji: 'ℹ️', title: 'About AutiCare',              subtitle: 'Version, licenses & credits',           color: const Color(0xFF5B8DEF), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()))),
              _SettingsTile(emoji: '💬', title: 'Send Feedback',               subtitle: 'Help us improve AutiCare',              color: const Color(0xFF9B8DEF), onTap: () => _showFeedbackDialog(context)),
              _SettingsTile(emoji: '⭐', title: 'Rate the App',                subtitle: 'Love AutiCare? Leave a review!',        color: const Color(0xFFFFC107), onTap: () {}),

              const SizedBox(height: 20),
              // Sign out
              _buildSignOutButton(context, auth),
              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, dynamic user, dynamic child) =>
      GestureDetector(
        onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF3A6BE0), Color(0xFF5B8DEF)],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppColors.softShadow,
          ),
          child: Row(children: [
            Container(width: 56, height: 56,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.2),
                    border: Border.all(color: Colors.white, width: 2)),
                child: Center(child: Text(
                  user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : '👤',
                  style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.w800),
                ))),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(user?.name ?? 'Care Giver', overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
              Text(user?.email ?? '', overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12)),
              if (child != null) ...[
                const SizedBox(height: 4),
                Text('Child: ${child.name} · ${child.ageYears}y', overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ])),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ]),
        ),
      );

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
        color: AppColors.textHint, letterSpacing: 1.1)),
  );

  Widget _buildSignOutButton(BuildContext context, AuthProvider auth) =>
      SizedBox(width: double.infinity, child: OutlinedButton.icon(
        onPressed: () async {
          final confirm = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Sign Out?', style: TextStyle(fontWeight: FontWeight.w800)),
            content: const Text('You will be signed out of AutiCare.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign Out', style: TextStyle(color: AppColors.error))),
            ],
          ));
          if (confirm == true && context.mounted) {
            await auth.signOut();
            if (context.mounted) Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
          }
        },
        icon: const Icon(Icons.logout_rounded, color: AppColors.error),
        label: const Text('Sign Out', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: AppColors.error.withOpacity(0.4)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ));

  void _showExportDialog(BuildContext context) => showDialog(context: context, builder: (_) => AlertDialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    title: const Text('Export Data', style: TextStyle(fontWeight: FontWeight.w800)),
    content: const Column(mainAxisSize: MainAxisSize.min, children: [
      Text('Choose what to export:'),
      SizedBox(height: 12),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      ElevatedButton(
        onPressed: () { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('📄 Report exported!'))); },
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        child: const Text('Export PDF', style: TextStyle(color: Colors.white)),
      ),
    ],
  ));

  void _showClearDataDialog(BuildContext context) => showDialog(context: context, builder: (_) => AlertDialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    title: const Text('Clear App Data?', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.error)),
    content: const Text('This will clear all local cached data. Your cloud data will remain safe.'),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      TextButton(onPressed: () { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Local data cleared'))); },
          child: const Text('Clear', style: TextStyle(color: AppColors.error))),
    ],
  ));

  void _showFeedbackDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Send Feedback 💬', style: TextStyle(fontWeight: FontWeight.w800)),
      content: TextField(controller: ctrl, maxLines: 4,
          decoration: InputDecoration(hintText: 'Tell us what you think...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Feedback sent! Thank you.'))); },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          child: const Text('Send', style: TextStyle(color: Colors.white)),
        ),
      ],
    ));
  }
}

class _SettingsTile extends StatelessWidget {
  final String emoji, title, subtitle;
  final Color color;
  final VoidCallback onTap;
  const _SettingsTile({required this.emoji, required this.title, required this.subtitle, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: Container(width: 42, height: 42,
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
          child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20)))),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
