import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../constants/app_constants.dart';
import '../../models/meal_model.dart';

class MealDetailScreen extends StatelessWidget {
  final MealModel meal;
  const MealDetailScreen({super.key, required this.meal});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 250, // ✅ FIX 2: increased from 220 to 250 to prevent column overflow
          pinned: true,
          backgroundColor: AppColors.secondary,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF4CAF87), Color(0xFF7EC8A4)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
              ),
              // ✅ FIX 2: wrap Column in SafeArea + use mainAxisSize.min to avoid overflow
              child: SafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 20),
                    Text(meal.emoji, style: const TextStyle(fontSize: 64)), // slightly smaller emoji
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        meal.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Nunito',
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meal.time,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Quick stats row
              _buildQuickStats().animate().fadeIn().slideY(begin: 0.1),
              const SizedBox(height: 20),

              // Status badge
              if (meal.isCompleted || meal.isMissed || meal.isRecommended) ...[
                _buildStatusBadge().animate().fadeIn(),
                const SizedBox(height: 16),
              ],

              // ── Feature 4: Full Nutrient Panel ──────────────────────────
              _sectionHeader('🧪 Full Nutrient Profile'),
              const SizedBox(height: 12),
              _buildNutrientPanel().animate().fadeIn(delay: 80.ms),
              const SizedBox(height: 24),

              // Ingredients
              _sectionHeader('🥄 Ingredients'),
              const SizedBox(height: 10),
              _buildIngredients().animate().fadeIn(delay: 100.ms),
              const SizedBox(height: 24),

              // Key nutrients chips
              _sectionHeader('💊 Key Nutrients'),
              const SizedBox(height: 10),
              _buildNutrients().animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 24),

              // Autism benefits
              _buildAutismBenefits().animate().fadeIn(delay: 300.ms),
              const SizedBox(height: 24),

              // Autism note
              if (meal.autismNote != null)
                _buildAutismNote().animate().fadeIn(delay: 350.ms),
              if (meal.autismNote != null) const SizedBox(height: 24),

              // Preparation tips
              _buildPreparationTips().animate().fadeIn(delay: 400.ms),
              const SizedBox(height: 80),
            ]),
          ),
        ),
      ]),
    );
  }

  // ── Quick stats ───────────────────────────────────────────────────────────
  Widget _buildQuickStats() => Row(children: [
    _statCard('🥩', '${meal.protein.toStringAsFixed(1)}g', 'Protein', AppColors.accent),
    const SizedBox(width: 8),
    _statCard('🔥', '${meal.calories}', 'Calories', AppColors.primary),
    const SizedBox(width: 8),
    _statCard('🌾', '${meal.carbs.toStringAsFixed(1)}g', 'Carbs', AppColors.secondary),
    const SizedBox(width: 8),
    _statCard('🫒', '${meal.fat.toStringAsFixed(1)}g', 'Fat', const Color(0xFF9C27B0)),
  ]);

  Widget _statCard(String emoji, String value, String label, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withOpacity(0.3))),
      child: Column(children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: color)),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
      ]),
    ),
  );

  // ── Feature 4: Full Nutrient Panel ────────────────────────────────────────
  Widget _buildNutrientPanel() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: AppColors.cardShadow,
    ),
    child: Column(children: [
      // Macros row
      Row(children: [
        const Text('📊', style: TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        const Text('Macronutrients', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, fontFamily: 'Nunito')),
      ]),
      const SizedBox(height: 12),
      _nutrientBar('🥩 Protein',    meal.protein,  20.0, 'g', const Color(0xFFFF7043)),
      _nutrientBar('🌾 Carbs',      meal.carbs,    60.0, 'g', const Color(0xFF2196F3)),
      _nutrientBar('🫒 Fat',        meal.fat,      25.0, 'g', const Color(0xFF9C27B0)),
      _nutrientBar('🌿 Fiber',      meal.fiber,    10.0, 'g', const Color(0xFF4CAF50)),
      _nutrientBar('🐟 Omega-3',    meal.omega3,   2.0,  'g', const Color(0xFF00BCD4)),

      const Divider(height: 20),

      // Micronutrients
      Row(children: [
        const Text('🔬', style: TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        const Text('Micronutrients', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, fontFamily: 'Nunito')),
      ]),
      const SizedBox(height: 12),
      _nutrientBar('🦴 Calcium',    meal.calcium.toDouble(),  300.0, 'mg', const Color(0xFF607D8B)),
      _nutrientBar('🩸 Iron',       meal.iron,   5.0,   'mg', const Color(0xFFE53935)),
      _nutrientBar('☀️ Vitamin D',  meal.vitaminD, 5.0,  'mcg', const Color(0xFFFFC107)),
      _nutrientBar('🧠 Choline',    meal.choline,  200.0, 'mg', const Color(0xFF6C63FF)),
    ]),
  );

  Widget _nutrientBar(String label, double value, double maxVal, String unit, Color color) {
    final progress = (value / maxVal).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        SizedBox(width: 110, child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress, minHeight: 8,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ])),
        const SizedBox(width: 8),
        SizedBox(width: 50, child: Text(
          '${value > 10 ? value.round() : value.toStringAsFixed(1)}$unit',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
          textAlign: TextAlign.right,
        )),
      ]),
    );
  }

  // ── Status badge ──────────────────────────────────────────────────────────
  Widget _buildStatusBadge() {
    Color color; String label;
    if (meal.isCompleted) { color = AppColors.success; label = '✅ Completed today'; }
    else if (meal.isMissed) { color = AppColors.error; label = '❌ Missed — Will be rescheduled next week'; }
    else { color = AppColors.primary; label = '⭐ Recommended for next week'; }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.4))),
      child: Row(children: [
        Expanded(child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13))),
      ]),
    );
  }

  // ── Ingredients ───────────────────────────────────────────────────────────
  Widget _buildIngredients() => Column(
    children: meal.ingredients.map((ingredient) => Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: AppColors.cardShadow),
      child: Row(children: [
        Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle)),
        const SizedBox(width: 12),
        Expanded(child: Text(ingredient, style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, fontWeight: FontWeight.w500))),
      ]),
    )).toList(),
  );

  // ── Nutrient chips ────────────────────────────────────────────────────────
  Widget _buildNutrients() => Wrap(
    spacing: 8, runSpacing: 8,
    children: meal.nutrients.map((n) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.secondary.withOpacity(0.1), borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.secondary.withOpacity(0.3)),
      ),
      child: Text(n, style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w600, fontSize: 13)),
    )).toList(),
  );

  // ── Autism benefits ───────────────────────────────────────────────────────
  Widget _buildAutismBenefits() {
    final text = meal.benefits ?? _buildDefaultBenefits();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryLight.withOpacity(0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🧠', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          const Text('Autism Benefits', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primary, fontFamily: 'Nunito')),
        ]),
        const SizedBox(height: 10),

        // ✅ FIX 1: replaced Row with Wrap so badges wrap on small screens
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _scoreBadge('🧠 Brain', meal.brainScore, const Color(0xFF6C63FF)),
            _scoreBadge('🦠 Gut', meal.gutScore, const Color(0xFF4CAF50)),
            _scoreBadge('⭐ Autism', meal.autismScore, AppColors.accent),
          ],
        ),

        const SizedBox(height: 12),
        Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5)),
      ]),
    );
  }

  Widget _scoreBadge(String label, int score, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
      const SizedBox(width: 4),
      Text('$score/10', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
    ]),
  );

  String _buildDefaultBenefits() {
    final benefits = <String>[];
    for (final nutrient in meal.nutrients) {
      switch (nutrient.toLowerCase()) {
        case 'omega-3 (ala)':
        case 'dha/epa omega-3':
        case 'dha omega-3':
          benefits.add('Omega-3 fatty acids reduce repetitive behaviors and improve social interaction in children with autism.');
          break;
        case 'probiotics':
          benefits.add('Probiotics support the gut-brain axis, which plays a key role in autism symptoms and GI health.');
          break;
        case 'choline':
          benefits.add('Choline is essential for acetylcholine neurotransmitter — critical for memory, learning and brain development.');
          break;
        case 'magnesium':
          benefits.add('Magnesium activates GABA receptors reducing anxiety, hyperactivity and improving sleep quality.');
          break;
        case 'iron':
          benefits.add('Iron is crucial for dopamine synthesis — a key neurotransmitter dysregulated in autism.');
          break;
        case 'calcium':
          benefits.add('Calcium supports nerve signal transmission and neurotransmitter release in the brain.');
          break;
        case 'tryptophan':
          benefits.add('Tryptophan converts to serotonin → melatonin, improving mood regulation and sleep in autistic children.');
          break;
        case 'folate':
          benefits.add('Folate supports DNA methylation and neural development pathways often affected in autism.');
          break;
      }
    }
    if (benefits.isEmpty) return 'This meal provides essential nutrients that support overall brain development and gut health.';
    return benefits.take(2).join('\n\n');
  }

  // ── Autism note ───────────────────────────────────────────────────────────
  Widget _buildAutismNote() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.amber.shade50, borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.amber.shade200),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('💡', style: TextStyle(fontSize: 20)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Autism Feeding Tip', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFFE65100))),
        const SizedBox(height: 4),
        Text(meal.autismNote!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5)),
      ])),
    ]),
  );

  // ── Preparation tips ──────────────────────────────────────────────────────
  Widget _buildPreparationTips() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: AppColors.cardShadow),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [
        Text('👩‍🍳', style: TextStyle(fontSize: 20)),
        SizedBox(width: 8),
        Text('Preparation Tips', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.textPrimary, fontFamily: 'Nunito')),
      ]),
      const SizedBox(height: 12),
      ..._getPreparationTips().map((tip) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('💡 ', style: TextStyle(fontSize: 13)),
          Expanded(child: Text(tip, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4))),
        ]),
      )),
    ]),
  );

  Widget _sectionHeader(String text) => Text(text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary, fontFamily: 'Nunito'));

  String _categoryLabel(String cat) {
    const map = {'breakfast': 'Breakfast', 'lunch': 'Lunch', 'dinner': 'Dinner',
      'snack': 'Snack', 'morning_milk': 'Milk', 'evening_snack': 'Snack', 'bedtime_milk': 'Milk'};
    return map[cat] ?? 'Meal';
  }

  List<String> _getPreparationTips() {
    final name = meal.name.toLowerCase();
    if (name.contains('milk')) {
      return ['Always serve at a comfortable warm temperature (not hot)', 'Use the same cup every time to maintain routine', 'Add honey after warming, not before, to preserve nutrients'];
    } else if (name.contains('egg')) {
      return ['Scramble eggs on low heat for soft, easy-to-chew texture', 'Avoid adding too many spices — keep it simple for sensitive children', 'Cut toast into small, manageable pieces'];
    } else if (name.contains('oat') || name.contains('porridge') || name.contains('ragi')) {
      return ['Cook with milk instead of water for extra nutrition', 'Allow to cool slightly before serving to avoid burns', 'Keep consistency the same every time — autistic children prefer predictable textures'];
    } else if (name.contains('idli')) {
      return ['Steam until very soft — this maximizes probiotic content', 'Serve with same chutney every time for routine comfort', 'Small pieces help develop self-feeding motor skills'];
    } else if (name.contains('khichdi') || name.contains('dal')) {
      return ['Cook until very soft/mushy for easy digestion', 'Add ghee at the end to preserve nutrients', 'Keep the consistency the same each time'];
    }
    return [
      'Maintain consistent meal times every day — routine is important for children with autism',
      'Serve food at a consistent temperature each time',
      'Use the same plates and utensils to reduce anxiety around meal times',
      'Introduce new foods gradually alongside familiar favorites',
    ];
  }
}