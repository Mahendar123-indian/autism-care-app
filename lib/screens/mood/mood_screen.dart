import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../constants/app_constants.dart';
import '../../providers/child_provider.dart';
import '../../services/api_service.dart';

class MoodScreen extends StatefulWidget {
  const MoodScreen({super.key});

  @override
  State<MoodScreen> createState() => _MoodScreenState();
}

class _MoodScreenState extends State<MoodScreen> {
  int     _selectedMood = 0;
  bool    _isSaving     = false;
  bool    _isLoading    = true;

  final List<String>         _selectedSymptoms = [];
  final List<String>         _selectedTriggers = [];
  final TextEditingController _notesCtrl        = TextEditingController();
  List<Map<String, dynamic>>  _moodHistory      = [];

  final ApiService _api = ApiService();

  final List<Map<String, dynamic>> _moods = [
    {'emoji': '😢', 'label': 'Sad',     'score': 1, 'color': const Color(0xFF90CAF9)},
    {'emoji': '😠', 'label': 'Upset',   'score': 2, 'color': const Color(0xFFEF9A9A)},
    {'emoji': '😐', 'label': 'Okay',    'score': 3, 'color': const Color(0xFFFFCC02)},
    {'emoji': '🙂', 'label': 'Good',    'score': 4, 'color': const Color(0xFFA5D6A7)},
    {'emoji': '😊', 'label': 'Happy',   'score': 5, 'color': const Color(0xFF80DEEA)},
    {'emoji': '🤩', 'label': 'Amazing', 'score': 6, 'color': const Color(0xFFCE93D8)},
  ];

  final List<String> _symptoms = [
    'Stimming', 'Meltdown', 'Anxiety', 'Sleep issues',
    'Hyperactivity', 'Self-harm', 'Aggression', 'Withdrawal',
    'Communication difficulty', 'Sensory sensitivity',
  ];

  final List<String> _triggers = [
    'Loud noise', 'Crowded place', 'Change in routine',
    'New food', 'Screen time', 'Tired', 'Hungry',
    'Uncomfortable clothing', 'Social situation', 'Unknown',
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      final child = context.read<ChildProvider>().child;
      if (child?.id != null && child!.id!.isNotEmpty) {
        final result = await _api.getMoodHistory(child.id!, limit: 30);
        if (result['success'] == true) {
          final data    = result['data'] as Map<String, dynamic>;
          final entries = data['entries'] as List<dynamic>;
          setState(() {
            _moodHistory = entries.map((e) => e as Map<String, dynamic>).toList();
            _isLoading   = false;
          });
          return;
        }
      }
      await _loadLocalHistory();
    } catch (_) {
      await _loadLocalHistory();
    }
  }

  Future<void> _loadLocalHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('mood_history');
      if (saved != null) {
        final list = jsonDecode(saved) as List;
        setState(() {
          _moodHistory = list.cast<Map<String, dynamic>>();
        });
      }
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  Future<void> _saveMoodLog() async {
    if (_selectedMood == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content:         Text('Please select a mood first 😊'),
        backgroundColor: AppColors.error,
        behavior:        SnackBarBehavior.floating,
      ));
      return;
    }

    setState(() => _isSaving = true);

    try {
      final mood  = _moods[_selectedMood - 1];
      final child = context.read<ChildProvider>().child;

      final entry = {
        'moodScore': mood['score'],
        'moodLabel': mood['label'],
        'moodEmoji': mood['emoji'],
        'symptoms':  _selectedSymptoms,
        'triggers':  _selectedTriggers,
        'notes':     _notesCtrl.text.trim(),
        'loggedAt':  DateTime.now().toIso8601String(),
      };

      if (child?.id != null && child!.id!.isNotEmpty) {
        final payload = {...entry, 'childId': child.id!};
        final result  = await _api.logMood(payload);
        if (result['success'] == true) {
          final data     = result['data'] as Map<String, dynamic>;
          final newEntry = data['entry'] as Map<String, dynamic>;
          setState(() => _moodHistory.insert(0, newEntry));
        } else {
          await _saveLocalEntry(entry);
        }
      } else {
        await _saveLocalEntry(entry);
      }

      setState(() {
        _selectedMood = 0;
        _selectedSymptoms.clear();
        _selectedTriggers.clear();
        _notesCtrl.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:         Text('Mood logged successfully! ✅'),
          backgroundColor: AppColors.success,
          behavior:        SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:         Text('Error saving mood: $e'),
          backgroundColor: AppColors.error,
          behavior:        SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveLocalEntry(Map<String, dynamic> entry) async {
    _moodHistory.insert(0, entry);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mood_history', jsonEncode(_moodHistory));
    } catch (_) {}
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 160,
            pinned:          true,
            backgroundColor: const Color(0xFF9B8DEF),
            leading: IconButton(
              icon:      const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF7B6FE0), Color(0xFF9B8DEF)],
                    begin:  Alignment.topLeft,
                    end:    Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('😊 Mood Tracker',
                        style: TextStyle(
                            color:      Colors.white,
                            fontSize:   22,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'Nunito')),
                    const SizedBox(height: 4),
                    Text(
                      'Logged ${_moodHistory.length} times · Saved to MongoDB ☁️',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Mood Selector ──────────────────────────────────────
                  _buildCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _cardTitle('How is your child feeling? 💭'),
                        const SizedBox(height: 16),
                        // ── FIX: Use Wrap instead of Row to prevent overflow ──
                        Wrap(
                          alignment:   WrapAlignment.spaceEvenly,
                          spacing:     8,
                          runSpacing:  8,
                          children: _moods.asMap().entries.map((e) {
                            final idx      = e.key + 1;
                            final mood     = e.value;
                            final selected = _selectedMood == idx;
                            final color    = mood['color'] as Color;
                            return GestureDetector(
                              onTap: () => setState(() => _selectedMood = idx),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width:   52,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 8),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? color.withOpacity(0.2)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected ? color : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(mood['emoji'],
                                        style: TextStyle(
                                            fontSize: selected ? 30 : 26)),
                                    const SizedBox(height: 4),
                                    Text(mood['label'],
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w600,
                                            color: selected
                                                ? color
                                                : AppColors.textHint)),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(),
                  const SizedBox(height: 16),

                  // ── Symptoms ───────────────────────────────────────────
                  _buildCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _cardTitle('Any symptoms today? 🔍'),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8, runSpacing: 8,
                          children: _symptoms.map((s) {
                            final selected = _selectedSymptoms.contains(s);
                            return GestureDetector(
                              onTap: () => setState(() => selected
                                  ? _selectedSymptoms.remove(s)
                                  : _selectedSymptoms.add(s)),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0xFF9B8DEF).withOpacity(0.15)
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected
                                        ? const Color(0xFF9B8DEF)
                                        : Colors.transparent,
                                  ),
                                ),
                                child: Text(s,
                                    style: TextStyle(
                                        fontSize:   12,
                                        fontWeight: FontWeight.w600,
                                        color: selected
                                            ? const Color(0xFF9B8DEF)
                                            : AppColors.textSecondary)),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 100.ms),
                  const SizedBox(height: 16),

                  // ── Triggers ───────────────────────────────────────────
                  _buildCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _cardTitle('Possible triggers? ⚡'),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8, runSpacing: 8,
                          children: _triggers.map((t) {
                            final selected = _selectedTriggers.contains(t);
                            return GestureDetector(
                              onTap: () => setState(() => selected
                                  ? _selectedTriggers.remove(t)
                                  : _selectedTriggers.add(t)),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.accent.withOpacity(0.15)
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.accent
                                        : Colors.transparent,
                                  ),
                                ),
                                child: Text(t,
                                    style: TextStyle(
                                        fontSize:   12,
                                        fontWeight: FontWeight.w600,
                                        color: selected
                                            ? AppColors.accent
                                            : AppColors.textSecondary)),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 200.ms),
                  const SizedBox(height: 16),

                  // ── Notes ──────────────────────────────────────────────
                  _buildCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _cardTitle('Additional notes 📝'),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _notesCtrl,
                          maxLines:   3,
                          decoration: InputDecoration(
                            hintText:  'Any observations about your child today...',
                            hintStyle: const TextStyle(fontSize: 13),
                            filled:    true,
                            fillColor: Colors.grey.shade50,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:   BorderSide.none),
                            enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.shade200)),
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 300.ms),
                  const SizedBox(height: 20),

                  // ── Save button ────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveMoodLog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF9B8DEF),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        elevation: 0,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                          width: 22, height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                          : const Text('Save Mood Log ✅',
                          style: TextStyle(
                              color:      Colors.white,
                              fontSize:   16,
                              fontWeight: FontWeight.w700)),
                    ),
                  ).animate().fadeIn(delay: 400.ms),

                  const SizedBox(height: 32),

                  // ── History ────────────────────────────────────────────
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (_moodHistory.isNotEmpty) ...[
                    Row(children: [
                      _cardTitle('Recent History 📊'),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF9B8DEF).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_moodHistory.length} entries',
                          style: const TextStyle(
                              fontSize:   11,
                              color:      Color(0xFF9B8DEF),
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    ..._moodHistory.take(10).map(_buildHistoryCard),
                  ],

                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> entry) {
    final rawDate = entry['loggedAt'] ?? entry['timestamp'] ?? '';
    DateTime? date;
    try { date = DateTime.parse(rawDate); } catch (_) {}

    final symptoms = List<String>.from(entry['symptoms'] ?? []);
    final triggers = List<String>.from(entry['triggers'] ?? []);

    return Container(
      margin:  const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow:    AppColors.cardShadow,
      ),
      child: Row(children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            color:        const Color(0xFF9B8DEF).withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Text(entry['moodEmoji'] ?? '😊',
                style: const TextStyle(fontSize: 26)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(entry['moodLabel'] ?? 'Good',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14,
                          color:      AppColors.textPrimary),
                      overflow: TextOverflow.ellipsis),
                ),
                if (date != null)
                  Text(
                    '${date.day}/${date.month} '
                        '${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textHint),
                  ),
              ]),
              if (symptoms.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('Symptoms: ${symptoms.join(', ')}',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
              if (triggers.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text('Triggers: ${triggers.join(', ')}',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
              if ((entry['notes'] as String?)?.isNotEmpty == true) ...[
                const SizedBox(height: 4),
                Text(entry['notes'],
                    style: const TextStyle(
                        fontSize:  12,
                        color:     AppColors.textPrimary,
                        fontStyle: FontStyle.italic),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ],
          ),
        ),
      ]),
    ).animate().fadeIn();
  }

  Widget _buildCard({required Widget child}) => Container(
    padding:    const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color:        Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow:    AppColors.cardShadow,
    ),
    child: child,
  );

  Widget _cardTitle(String text) => Text(text,
      style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize:   15,
          color:      AppColors.textPrimary,
          fontFamily: 'Nunito'));
}