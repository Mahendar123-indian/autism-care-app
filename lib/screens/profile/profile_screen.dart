import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/child_provider.dart';
import '../../providers/diet_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppColors.primary,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: _buildHeader(context),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildChildCard(context).animate().fadeIn(),
                  const SizedBox(height: 16),
                  _buildParentCard(context).animate().fadeIn(delay: 100.ms),
                  const SizedBox(height: 16),
                  _buildSettingsCard(context).animate().fadeIn(delay: 200.ms),
                  const SizedBox(height: 16),
                  _buildAutismInfo().animate().fadeIn(delay: 300.ms),
                  const SizedBox(height: 16),
                  _buildLogoutButton(context).animate().fadeIn(delay: 400.ms),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── FIX: Use LayoutBuilder to constrain the header column height properly ─
  Widget _buildHeader(BuildContext context) =>
      Consumer2<AuthProvider, ChildProvider>(
        builder: (_, auth, child, __) => Container(
          decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
          padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    shape:  BoxShape.circle,
                    color:  Colors.white.withOpacity(0.2),
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  child: Center(
                    child: Text(
                      auth.user?.name?.isNotEmpty == true
                          ? auth.user!.name![0].toUpperCase() : '👤',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 24,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  auth.user?.name ?? 'Parent/Caregiver',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 16,
                      fontWeight: FontWeight.w800, fontFamily: 'Nunito'),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  auth.user?.email ?? '',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
                if (child.child != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '👶 Caring for ${child.child!.name}',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 11,
                          fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );

  Widget _buildChildCard(BuildContext context) =>
      Consumer<ChildProvider>(builder: (_, cp, __) {
        final child = cp.child;
        if (child == null) {
          return GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.childSetup),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(children: [
                Text('👶', style: TextStyle(fontSize: 36)),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("No Child Profile",
                          style: TextStyle(
                              color: Colors.white, fontSize: 16,
                              fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
                      Text("Tap to set up your child's profile",
                          style: TextStyle(color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
              ]),
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color:        Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow:    AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Text('👶', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text("Child's Profile",
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16,
                          color: AppColors.textPrimary, fontFamily: 'Nunito')),
                ),
                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, AppRoutes.childSetup),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color:        AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('Edit',
                        style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                ),
              ]),
              const Divider(height: 20),
              _infoRow('Name',   child.name),
              _infoRow('Age',    child.ageDisplay),
              _infoRow('Gender', child.gender == 'male' ? '👦 Boy' : '👧 Girl'),
              _infoRow('Weight', '${child.weight} kg'),
              _infoRow('Height', '${child.height} cm'),
              _infoRow('BMI',
                  '${child.bmi.toStringAsFixed(1)} (${child.bmiCategory}) ${child.bmiEmoji}'),
              _infoRow('Daily Calories', '${child.adjustedCalorieNeeds} cal/day'),
              if (child.allergies.isNotEmpty)
                _infoRow('Allergies', child.allergies.join(', ')),
              if (child.dietaryRestrictions.isNotEmpty)
                _infoRow('Diet', child.dietaryRestrictions.join(', ')),
            ],
          ),
        );
      });

  Widget _buildParentCard(BuildContext context) =>
      Consumer<AuthProvider>(builder: (_, auth, __) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow:    AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(children: [
              Text('👤', style: TextStyle(fontSize: 22)),
              SizedBox(width: 8),
              Text('Parent / Caregiver',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16,
                      fontFamily: 'Nunito')),
            ]),
            const Divider(height: 20),
            _infoRow('Name',    auth.user?.name ?? 'N/A'),
            _infoRow('Email',   auth.user?.email ?? 'N/A'),
            _infoRow('Role',    auth.user?.role ?? 'Parent'),
            _infoRow('Account', 'Active ✅'),
          ],
        ),
      ));

  Widget _buildSettingsCard(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color:        Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow:    AppColors.cardShadow,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Text('⚙️', style: TextStyle(fontSize: 22)),
          SizedBox(width: 8),
          Text('App Settings',
              style: TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 16,
                  fontFamily: 'Nunito')),
        ]),
        const Divider(height: 20),
        _settingRow(context, '🔔', 'Meal Reminders',  'Get notified for meal times'),
        _settingRow(context, '💊', 'Med Reminders',   'Get notified for medications'),
        _settingRow(context, '📊', 'Weekly Report',   'Summary every Sunday'),
        _settingRow(context, '🔒', 'Privacy',         'Your data is secure'),
      ],
    ),
  );

  Widget _buildAutismInfo() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: AppColors.cardGradient,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.primaryLight.withOpacity(0.3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Text('🧠', style: TextStyle(fontSize: 22)),
          SizedBox(width: 8),
          Text('About This App',
              style: TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 16,
                  color: AppColors.primary, fontFamily: 'Nunito')),
        ]),
        const SizedBox(height: 12),
        const Text(
          'This app is specifically designed for caregivers of children aged 1-5 years '
              'with Autism Spectrum Disorder (ASD). It provides personalized nutrition plans, '
              'medication tracking, and mood monitoring to support your child\'s development.',
          style: TextStyle(
              fontSize: 13, color: AppColors.textSecondary, height: 1.6),
        ),
        const SizedBox(height: 12),
        const Text('Key Features:',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
        const SizedBox(height: 8),
        ...[
          '🥗 Personalized autism-friendly meal plans',
          '💊 Supplement & medication tracking',
          '❌ Missed meal rescheduling to next week',
          '😊 Daily mood and behavior logging',
          '📊 Weekly progress reports',
          '🧠 Evidence-based autism nutrition insights',
        ].map((f) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(f,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textSecondary)),
        )),
      ],
    ),
  );

  Widget _buildLogoutButton(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: () async {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: const Text('Sign Out?'),
            content: const Text('Are you sure you want to sign out?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Sign Out',
                    style: TextStyle(color: AppColors.error)),
              ),
            ],
          ),
        );
        if (confirmed == true && context.mounted) {
          await context.read<AuthProvider>().signOut();
          Navigator.pushNamedAndRemoveUntil(
              context, AppRoutes.login, (_) => false);
        }
      },
      icon: const Icon(Icons.logout_rounded, color: AppColors.error),
      label: const Text('Sign Out',
          style: TextStyle(
              color: AppColors.error, fontWeight: FontWeight.w700,
              fontSize: 15)),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: AppColors.error, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    ),
  );

  // ── FIX: Use Flexible on value text to prevent overflow ──────────────────
  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      SizedBox(
        width: 110,
        child: Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 13,
                fontWeight: FontWeight.w500)),
      ),
      Expanded(
        child: Text(value,
            style: const TextStyle(
                color: AppColors.textPrimary, fontSize: 13,
                fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
            maxLines: 2),
      ),
    ]),
  );

  Widget _settingRow(BuildContext context, String emoji,
      String title, String subtitle) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14,
                        color: AppColors.textPrimary)),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios_rounded,
              size: 14, color: AppColors.textHint),
        ]),
      );
}