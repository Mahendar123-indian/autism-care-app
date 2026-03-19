import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../services/alarm_settings_helper.dart';

// ── Alarm Setup Card ──────────────────────────────────────────────────────
// Shows on home screen after first login.
// Detects phone brand and shows exact steps for that phone.
// Disappears permanently once user taps "Done".
class AlarmSetupCard extends StatefulWidget {
  const AlarmSetupCard({super.key});

  @override
  State<AlarmSetupCard> createState() => _AlarmSetupCardState();
}

class _AlarmSetupCardState extends State<AlarmSetupCard> {
  bool           _visible   = false;
  bool           _expanded  = false;
  PhoneBrand?    _brand;
  BrandInstructions? _instructions;

  @override
  void initState() {
    super.initState();
    _checkIfNeeded();
  }

  Future<void> _checkIfNeeded() async {
    final configured = await AlarmSettingsHelper.instance.isConfigured();
    if (configured) return; // already done — don't show

    final brand        = await AlarmSettingsHelper.instance.detectBrand();
    final instructions = AlarmSettingsHelper.instance.getInstructions(brand);

    if (mounted) {
      setState(() {
        _brand        = brand;
        _instructions = instructions;
        _visible      = true;
      });
    }
  }

  Future<void> _markDone() async {
    await AlarmSettingsHelper.instance.markConfigured();
    if (mounted) setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible || _instructions == null) return const SizedBox.shrink();

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        decoration: BoxDecoration(
          color:        const Color(0xFFFFF3E0),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFF9800).withOpacity(0.4)),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color:        const Color(0xFFFF9800).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                        child: Text('⚠️',
                            style: TextStyle(fontSize: 20))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Enable alarm sound',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize:   14,
                              color:      Color(0xFFE65100),
                              fontFamily: 'Nunito'),
                        ),
                        Text(
                          'Tap to see steps for ${_instructions!.brandName}',
                          style: const TextStyle(
                              fontSize: 12,
                              color:    AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFFE65100),
                  ),
                ]),
              ),
            ),

            // ── Expanded steps ───────────────────────────────────────────
            if (_expanded) ...[
              const Divider(height: 1, color: Color(0xFFFFCC80)),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Steps
                    ...List.generate(
                      _instructions!.steps.length,
                          (i) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 22, height: 22,
                              decoration: BoxDecoration(
                                color:        const Color(0xFFFF9800),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Center(
                                child: Text('${i + 1}',
                                    style: const TextStyle(
                                        color:      Colors.white,
                                        fontSize:   11,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _instructions!.steps[i],
                                style: const TextStyle(
                                    fontSize: 12,
                                    color:    AppColors.textPrimary,
                                    height:   1.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Action buttons
                    Row(children: [
                      // Open battery settings directly
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => AlarmSettingsHelper.instance
                              .openBatterySettings(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF9800),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            elevation: 0,
                          ),
                          child: const Text('Open Battery Settings',
                              style: TextStyle(
                                  color:      Colors.white,
                                  fontSize:   12,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Open notification settings directly
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => AlarmSettingsHelper.instance
                              .openNotificationSettings(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            elevation: 0,
                          ),
                          child: const Text('Open Notifications',
                              style: TextStyle(
                                  color:      Colors.white,
                                  fontSize:   12,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ]),

                    const SizedBox(height: 8),

                    // Done button
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: _markDone,
                        child: const Text(
                          'I have done all steps — dismiss',
                          style: TextStyle(
                              color:    AppColors.textSecondary,
                              fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}