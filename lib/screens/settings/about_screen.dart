import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('About AutiCare', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // App logo card
        Container(
          padding: const EdgeInsets.all(24), alignment: Alignment.center,
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF3A6BE0), Color(0xFF5B8DEF)],
              begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(20)),
          child: const Column(children: [
            Text('💙', style: TextStyle(fontSize: 56)),
            SizedBox(height: 10),
            Text('AutiCare', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white, fontFamily: 'Nunito')),
            SizedBox(height: 4),
            Text('Autism Care & Dietary Management', style: TextStyle(color: Colors.white70, fontSize: 13)),
            SizedBox(height: 8),
            Text('Version 1.0.0', style: TextStyle(color: Colors.white54, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 20),

        _section('About the App'),
        _infoCard('🎯', 'Mission', 'AutiCare is designed to help parents and caregivers of autistic children manage their daily routines, medications, diet, and mood tracking — all in one place.'),
        const SizedBox(height: 10),
        _infoCard('🤖', 'AI-Powered', 'AutiCare uses advanced AI (Claude by Anthropic) to provide personalized supplement recommendations, dosage calculations, and natural remedy suggestions based on your child\'s profile.'),
        const SizedBox(height: 10),
        _infoCard('🔒', 'Privacy First', 'All health data is encrypted and stored securely. We never share or sell your child\'s health information.'),

        const SizedBox(height: 20),
        _section('Features'),
        _featureRow('🥗', 'AI Meal Planning',         'Personalized nutrition plans'),
        _featureRow('💊', 'Medication Tracker',        'Smart alarms & adherence'),
        _featureRow('😊', 'Mood Tracking',             'Daily behavioral insights'),
        _featureRow('📊', 'Progress Reports',          'Weekly AI-generated reports'),
        _featureRow('🤖', 'AI Supplement Advisor',     'Evidence-based recommendations'),
        _featureRow('🔄', 'Refill Tracker',            'Never run out of medications'),
        _featureRow('🚨', 'Emergency Contacts',        'Quick access to doctors'),
        _featureRow('🏥', 'Prescription Manager',      'Digitize & store prescriptions'),

        const SizedBox(height: 20),
        _section('Technology'),
        _techRow('Flutter',    'Cross-platform mobile app'),
        _techRow('Node.js',    'Backend server'),
        _techRow('MongoDB',    'Secure database'),
        _techRow('Claude AI',  'AI recommendations'),
        _techRow('Firebase',   'Push notifications'),
        _techRow('Cloud Run',  'Scalable deployment'),

        const SizedBox(height: 20),
        Container(padding: const EdgeInsets.all(16), alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
            child: const Text('Made with ❤️ for autism families everywhere', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5))),
        const SizedBox(height: 40),
      ]),
    );
  }

  Widget _section(String title) => Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textHint, letterSpacing: 1.1)));

  Widget _infoCard(String emoji, String title, String body) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.cardShadow),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5)),
        ])),
      ]));

  Widget _featureRow(String emoji, String title, String subtitle) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: AppColors.cardShadow),
          child: Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ])),
          ])));

  Widget _techRow(String tech, String desc) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: AppColors.cardShadow),
          child: Row(children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
            const SizedBox(width: 12),
            Text(tech, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(width: 8),
            Text('—', style: const TextStyle(color: AppColors.textHint)),
            const SizedBox(width: 8),
            Expanded(child: Text(desc, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
          ])));
}
