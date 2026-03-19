import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_constants.dart';
import '../../services/permission_service.dart';

class PermissionScreen extends StatefulWidget {
  // onComplete is called after permissions are handled.
  // It is a plain VoidCallback — no BuildContext captured from the caller,
  // so there is no stale-context crash when SplashScreen is replaced.
  final VoidCallback onComplete;

  const PermissionScreen({super.key, required this.onComplete});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _isRequesting = false;

  final List<_PermItem> _permissions = [
    _PermItem(
      icon:        '🔔',
      title:       'Notifications',
      description: 'Show medication alarms and meal reminders.',
      why:         'Required — without this no alarm will appear.',
      color:       const Color(0xFFFF7043),
    ),
    _PermItem(
      icon:        '⏰',
      title:       'Exact Alarms',
      description: 'Fire alarms at the precise scheduled time.',
      why:         'Required — alarms may be delayed without this.',
      color:       const Color(0xFF4CAF87),
    ),
    _PermItem(
      icon:        '📱',
      title:       'Display Over Apps',
      description: 'Show full-screen alarm on lock screen.',
      why:         'Required — alarm popup needs this on Android 14+.',
      color:       const Color(0xFF6C63FF),
    ),
    _PermItem(
      icon:        '🔋',
      title:       'Battery Optimization',
      description: 'Keep alarms running when phone is idle.',
      why:         'Required — prevents OEM from killing alarms.',
      color:       const Color(0xFF2196F3),
    ),
  ];

  Future<void> _requestPermissions() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);

    try {
      // requestAllPermissions completes quickly — settings-page permissions
      // are fire-and-forget inside PermissionService so this never hangs.
      await PermissionService.instance.requestAllPermissions(context);
    } catch (e) {
      debugPrint('[PermissionScreen] requestAllPermissions error: $e');
      // Proceed anyway — user can grant from settings later
    }

    // Mark done regardless of whether permissions were granted
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('permissions_requested', true);
    } catch (e) {
      debugPrint('[PermissionScreen] SharedPreferences error: $e');
    }

    if (mounted) setState(() => _isRequesting = false);

    // ✅ FIX: Only call onComplete if still mounted.
    // The crash "This widget has been unmounted" happened because
    // onComplete was called after the widget tree navigated away.
    if (mounted) widget.onComplete();
  }

  Future<void> _skip() async {
    if (_isRequesting) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('permissions_requested', true);
    } catch (_) {}
    // ✅ FIX: guard with mounted check
    if (mounted) widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),

              // ── Icon ─────────────────────────────────────────────────────
              Center(
                child: Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF7043), Color(0xFFFFAB91)],
                      begin: Alignment.topLeft,
                      end:   Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF7043).withOpacity(0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text('🔔', style: TextStyle(fontSize: 48)),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // ── Title ────────────────────────────────────────────────────
              const Text(
                'Enable Permissions',
                style: TextStyle(
                    fontSize:   26,
                    fontWeight: FontWeight.w800,
                    color:      AppColors.textPrimary,
                    fontFamily: 'Nunito'),
              ),
              const SizedBox(height: 8),
              const Text(
                'AutiCare needs these permissions to send '
                    'medication alarms and meal reminders for your child.',
                style: TextStyle(
                    fontSize: 14,
                    color:    AppColors.textSecondary,
                    height:   1.5),
              ),

              const SizedBox(height: 32),

              // ── Permission cards ─────────────────────────────────────────
              Expanded(
                child: ListView.separated(
                  physics:          const NeverScrollableScrollPhysics(),
                  shrinkWrap:       true,
                  itemCount:        _permissions.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder:      (_, i) =>
                      _PermissionCard(item: _permissions[i]),
                ),
              ),

              // ── MIUI tip ─────────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color:  Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('💡', style: TextStyle(fontSize: 18)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Redmi / MIUI extra step',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize:   13,
                                  color:      Color(0xFFE65100))),
                          SizedBox(height: 4),
                          Text(
                            'After allowing, also go to:\n'
                                'Security app → Autostart → enable AutismCare\n'
                                'Settings → Battery → No restrictions for AutismCare',
                            style: TextStyle(
                                fontSize: 12,
                                color:    AppColors.textSecondary,
                                height:   1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Allow button ─────────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isRequesting ? null : _requestPermissions,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:         AppColors.accent,
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    padding:   const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                  ),
                  child: _isRequesting
                      ? const SizedBox(
                      height: 22, width: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5))
                      : const Text(
                    'Allow Permissions',
                    style: TextStyle(
                        color:      Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize:   16,
                        fontFamily: 'Nunito'),
                  ),
                ),
              ),

              // ── Skip button ───────────────────────────────────────────────
              Center(
                child: TextButton(
                  onPressed: _isRequesting ? null : _skip,
                  child: const Text(
                    'Skip for now',
                    style: TextStyle(
                        color:    AppColors.textSecondary,
                        fontSize: 13),
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Permission Card ────────────────────────────────────────────────────────
class _PermissionCard extends StatelessWidget {
  final _PermItem item;
  const _PermissionCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow:    AppColors.cardShadow,
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color:        item.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
                child: Text(item.icon,
                    style: const TextStyle(fontSize: 24))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize:   14,
                        color:      AppColors.textPrimary)),
                const SizedBox(height: 3),
                Text(item.description,
                    style: const TextStyle(
                        fontSize: 12,
                        color:    AppColors.textSecondary,
                        height:   1.4)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color:        item.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(item.why,
                      style: TextStyle(
                          fontSize:   10,
                          fontWeight: FontWeight.w600,
                          color:      item.color)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PermItem {
  final String icon;
  final String title;
  final String description;
  final String why;
  final Color  color;

  const _PermItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.why,
    required this.color,
  });
}