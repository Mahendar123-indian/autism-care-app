import '../models/child_model.dart';
import '../models/meal_model.dart';

class NutritionService {
  static final NutritionService _instance = NutritionService._internal();
  factory NutritionService() => _instance;
  NutritionService._internal();

  // ── Daily protein targets by age (grams/day) per ICMR-NIN guidelines ─────
  static int dailyProteinTarget(int ageMonths) {
    if (ageMonths <= 12) return 12;
    if (ageMonths <= 24) return 14;
    if (ageMonths <= 36) return 16;
    if (ageMonths <= 48) return 20;
    return 22;
  }

  // ── Daily calorie targets by age + BMI ────────────────────────────────────
  static int dailyCalorieTarget(ChildModel child) {
    int base;
    final age = child.ageMonths;
    if (age <= 12)      base = 900;
    else if (age <= 24) base = 1000;
    else if (age <= 36) base = 1100;
    else if (age <= 48) base = 1200;
    else                base = 1300;
    switch (child.bmiCategory) {
      case 'underweight': return (base * 1.2).round();
      case 'overweight':  return (base * 0.88).round();
      default:            return base;
    }
  }

  static const List<Map<String, dynamic>> _foodDatabase = [
    // ── MORNING MILK ────────────────────────────────────────────────────────
    {
      'name': 'Warm Full Cream Milk', 'category': 'morning_milk', 'time': '7:00 AM',
      'emoji': '🥛', 'calories': 120, 'protein': 6.0, 'carbs': 11.0, 'fat': 5.0,
      'fiber': 0.0, 'omega3': 0.1, 'calcium': 200, 'iron': 0.1, 'vitaminD': 2.5, 'choline': 38.0,
      'ingredients': ['Full cream cow milk 200ml', 'Honey 1/2 tsp (age 12m+)'],
      'nutrients': ['Calcium', 'Vitamin D', 'Protein', 'Vitamin B12', 'Tryptophan'],
      'allergens': ['dairy'], 'ageMin': 12, 'ageMax': 60, 'texture': 'liquid',
      'sensoryColor': 'white', 'autism_score': 8, 'gut_score': 6, 'brain_score': 8,
      'tags': ['vegetarian'],
      'benefits': 'Calcium and Vitamin D essential for brain myelination. Tryptophan converts to serotonin improving mood and sleep.',
      'autismNote': 'Warm milk temperature preferred by most autistic children. Introduce gradually if texture-sensitive.',
    },
    {
      'name': 'Turmeric Golden Milk', 'category': 'morning_milk', 'time': '7:00 AM',
      'emoji': '🥛', 'calories': 130, 'protein': 5.5, 'carbs': 13.0, 'fat': 5.5,
      'fiber': 0.2, 'omega3': 0.1, 'calcium': 180, 'iron': 0.5, 'vitaminD': 2.0, 'choline': 35.0,
      'ingredients': ['Full cream milk 200ml', 'Turmeric powder 1/4 tsp', 'Black pepper pinch', 'Jaggery 1/2 tsp'],
      'nutrients': ['Calcium', 'Curcumin', 'Antioxidants', 'Anti-inflammatory', 'Vitamin D'],
      'allergens': ['dairy'], 'ageMin': 18, 'ageMax': 60, 'texture': 'liquid',
      'sensoryColor': 'golden yellow', 'autism_score': 9, 'gut_score': 7, 'brain_score': 9,
      'tags': ['vegetarian'],
      'benefits': 'Curcumin in turmeric has strong anti-inflammatory and neuroprotective properties. Studies show reduced autism severity scores.',
      'autismNote': 'Golden color may attract curious children. Black pepper increases curcumin absorption by 2000%.',
    },
    {
      'name': 'Banana Date Smoothie', 'category': 'morning_milk', 'time': '7:00 AM',
      'emoji': '🥤', 'calories': 180, 'protein': 5.0, 'carbs': 32.0, 'fat': 3.5,
      'fiber': 2.5, 'omega3': 0.1, 'calcium': 160, 'iron': 0.8, 'vitaminD': 1.5, 'choline': 20.0,
      'ingredients': ['Full cream milk 150ml', 'Banana 1/2 ripe', 'Dates 2 (deseeded)', 'Cardamom pinch'],
      'nutrients': ['Potassium', 'Magnesium', 'Calcium', 'Natural sugars', 'Vitamin B6'],
      'allergens': ['dairy'], 'ageMin': 12, 'ageMax': 60, 'texture': 'smooth',
      'sensoryColor': 'light yellow', 'autism_score': 9, 'gut_score': 8, 'brain_score': 8,
      'tags': ['vegetarian'],
      'benefits': 'Magnesium from banana+dates reduces hyperactivity. Potassium supports nerve function and communication.',
      'autismNote': 'Sweet taste widely accepted. Smooth texture suitable for texture-sensitive children.',
    },
    {
      'name': 'Almond Saffron Milk', 'category': 'morning_milk', 'time': '7:00 AM',
      'emoji': '🥛', 'calories': 145, 'protein': 5.5, 'carbs': 14.0, 'fat': 7.5,
      'fiber': 0.8, 'omega3': 0.2, 'calcium': 190, 'iron': 0.5, 'vitaminD': 2.0, 'choline': 30.0,
      'ingredients': ['Warm milk 180ml', 'Soaked almonds 5 (blended)', 'Saffron 2-3 strands', 'Jaggery 1/2 tsp'],
      'nutrients': ['Vitamin E', 'Magnesium', 'Calcium', 'Antioxidants', 'Healthy fats'],
      'allergens': ['dairy', 'tree nut'], 'ageMin': 24, 'ageMax': 60, 'texture': 'smooth',
      'sensoryColor': 'pale yellow', 'autism_score': 9, 'gut_score': 6, 'brain_score': 10,
      'tags': ['vegetarian'],
      'benefits': 'Almonds rich in Vitamin E protect brain cells. Saffron has evidence for improving autism-related behavior and sleep.',
      'autismNote': 'Gentle saffron aroma is calming. Vitamin E in almonds supports antioxidant defense, reduced in autistic children.',
    },
    // ── BREAKFAST ────────────────────────────────────────────────────────────
    {
      'name': 'Soft Idli with Coconut Chutney', 'category': 'breakfast', 'time': '8:00 AM',
      'emoji': '🍚', 'calories': 210, 'protein': 7.5, 'carbs': 38.0, 'fat': 3.5,
      'fiber': 2.0, 'omega3': 0.1, 'calcium': 50, 'iron': 1.5, 'vitaminD': 0.0, 'choline': 15.0,
      'ingredients': ['Steamed idli 3 pieces (rice + urad dal batter)', 'Coconut chutney 2 tbsp', 'Mild sambar 3 tbsp (optional)'],
      'nutrients': ['Probiotics', 'Protein', 'Iron', 'Fiber', 'Vitamin B complex'],
      'allergens': [], 'ageMin': 12, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'white', 'autism_score': 10, 'gut_score': 10, 'brain_score': 7,
      'tags': ['vegetarian', 'vegan', 'gluten_free', 'dairy_free'],
      'benefits': 'Fermented rice+lentil provides probiotics critical for gut-brain axis. Probiotics reduce GI symptoms affecting 70% of autistic children.',
      'autismNote': 'White color, soft texture, mild taste = highly accepted. Routine breakfast reduces mealtime anxiety.',
    },
    {
      'name': 'Oatmeal with Banana & Flaxseeds', 'category': 'breakfast', 'time': '8:00 AM',
      'emoji': '🥣', 'calories': 290, 'protein': 9.0, 'carbs': 46.0, 'fat': 7.5,
      'fiber': 5.5, 'omega3': 1.8, 'calcium': 60, 'iron': 2.0, 'vitaminD': 0.0, 'choline': 20.0,
      'ingredients': ['Rolled oats 50g', 'Banana 1/2 mashed', 'Ground flaxseeds 1 tsp', 'Warm milk or water 150ml', 'Honey 1/2 tsp', 'Cinnamon pinch'],
      'nutrients': ['Omega-3 (ALA)', 'Fiber', 'Potassium', 'Vitamin B6', 'Magnesium'],
      'allergens': ['gluten', 'dairy'], 'ageMin': 12, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'cream', 'autism_score': 9, 'gut_score': 9, 'brain_score': 9,
      'tags': ['vegetarian'],
      'benefits': 'Flaxseeds provide ALA Omega-3 supporting brain function. Magnesium reduces hyperactivity. Fiber feeds beneficial gut bacteria.',
      'autismNote': 'Consistent warm texture is comforting. Ground flaxseeds invisible when mixed — good for selective eaters.',
    },
    {
      'name': 'Scrambled Eggs with Vegetables', 'category': 'breakfast', 'time': '8:00 AM',
      'emoji': '🍳', 'calories': 310, 'protein': 15.0, 'carbs': 18.0, 'fat': 18.0,
      'fiber': 2.0, 'omega3': 0.4, 'calcium': 60, 'iron': 2.0, 'vitaminD': 1.5, 'choline': 250.0,
      'ingredients': ['Eggs 2 (omega-3 enriched if available)', 'Spinach chopped 2 tbsp', 'Carrot grated 1 tbsp', 'Ghee/butter 1/2 tsp', 'Turmeric pinch', 'Salt minimal', 'Whole wheat toast 1 slice'],
      'nutrients': ['Choline', 'Protein', 'Vitamin D', 'Vitamin B12', 'Selenium', 'Lutein'],
      'allergens': ['egg', 'gluten', 'dairy'], 'ageMin': 12, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'yellow', 'autism_score': 10, 'gut_score': 6, 'brain_score': 10,
      'tags': ['vegetarian'],
      'benefits': 'Eggs are #1 source of choline — critical for brain development and acetylcholine neurotransmitter. Studies link choline deficiency to autism risk.',
      'autismNote': 'Soft scrambled texture easy to eat. High nutrient density means even small portions provide significant brain nutrition.',
    },
    {
      'name': 'Ragi Porridge with Jaggery', 'category': 'breakfast', 'time': '8:00 AM',
      'emoji': '🥣', 'calories': 220, 'protein': 7.0, 'carbs': 40.0, 'fat': 3.5,
      'fiber': 3.8, 'omega3': 0.1, 'calcium': 180, 'iron': 3.9, 'vitaminD': 0.0, 'choline': 12.0,
      'ingredients': ['Finger millet (ragi) flour 50g', 'Water or milk 200ml', 'Jaggery 1 tsp', 'Cardamom pinch', 'Ghee 1/4 tsp'],
      'nutrients': ['Calcium', 'Iron', 'Fiber', 'Amino acids', 'Vitamin B complex', 'Tryptophan'],
      'allergens': ['dairy'], 'ageMin': 12, 'ageMax': 60, 'texture': 'smooth',
      'sensoryColor': 'brown', 'autism_score': 9, 'gut_score': 8, 'brain_score': 8,
      'tags': ['vegetarian', 'gluten_free'],
      'benefits': 'Ragi has highest calcium among cereals. High tryptophan content converts to serotonin. Amino acid methionine supports detoxification pathways altered in autism.',
      'autismNote': 'Smooth porridge consistency suits children who resist chunky textures. Warm temperature comforting.',
    },
    {
      'name': 'Moong Dal Cheela', 'category': 'breakfast', 'time': '8:00 AM',
      'emoji': '🫓', 'calories': 230, 'protein': 11.0, 'carbs': 32.0, 'fat': 5.5,
      'fiber': 3.5, 'omega3': 0.2, 'calcium': 55, 'iron': 2.5, 'vitaminD': 0.0, 'choline': 25.0,
      'ingredients': ['Yellow moong dal 60g (soaked, ground)', 'Grated carrot 2 tbsp', 'Spinach finely chopped 1 tbsp', 'Ginger grated 1/4 tsp', 'Ghee 1/2 tsp', 'Salt minimal'],
      'nutrients': ['Plant protein', 'Folate', 'Iron', 'Zinc', 'Fiber', 'Vitamin A'],
      'allergens': [], 'ageMin': 18, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'golden yellow', 'autism_score': 9, 'gut_score': 8, 'brain_score': 8,
      'tags': ['vegetarian', 'vegan', 'gluten_free', 'dairy_free'],
      'benefits': 'Folate from moong dal critical for neural development. Zinc deficiency linked to autism severity. Hidden vegetables provide micronutrients.',
      'autismNote': 'Pan-cooked flat shape — consistent predictable food. Can cut into same shapes daily to reduce novelty anxiety.',
    },
    // ── SNACK ─────────────────────────────────────────────────────────────────
    {
      'name': 'Banana with Walnut', 'category': 'snack', 'time': '10:30 AM',
      'emoji': '🍌', 'calories': 170, 'protein': 3.5, 'carbs': 28.0, 'fat': 7.0,
      'fiber': 3.0, 'omega3': 2.5, 'calcium': 20, 'iron': 0.5, 'vitaminD': 0.0, 'choline': 12.0,
      'ingredients': ['Banana 1 medium ripe', 'Walnuts 3-4 halves (crushed for age <3)', 'Honey drizzle optional'],
      'nutrients': ['Omega-3 (ALA)', 'Potassium', 'Magnesium', 'Serotonin precursors', 'Vitamin B6'],
      'allergens': ['tree nut'], 'ageMin': 18, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'yellow', 'autism_score': 10, 'gut_score': 8, 'brain_score': 10,
      'tags': ['vegetarian', 'vegan', 'dairy_free', 'gluten_free'],
      'benefits': 'Walnuts = highest omega-3 plant source. Banana provides tryptophan + B6 to synthesize serotonin. Serotonin dysregulation is a core feature of autism.',
      'autismNote': 'No preparation needed = no smell changes. Familiar yellow color. Soft texture. Ideal portable snack.',
    },
    {
      'name': 'Steamed Sweet Potato', 'category': 'snack', 'time': '10:30 AM',
      'emoji': '🍠', 'calories': 130, 'protein': 2.5, 'carbs': 29.0, 'fat': 0.5,
      'fiber': 4.5, 'omega3': 0.1, 'calcium': 38, 'iron': 0.8, 'vitaminD': 0.0, 'choline': 14.0,
      'ingredients': ['Sweet potato 100g (steamed, peeled)', 'Ghee 1/4 tsp', 'Salt minimal'],
      'nutrients': ['Vitamin A (beta-carotene)', 'Fiber', 'Potassium', 'Antioxidants', 'Vitamin C'],
      'allergens': [], 'ageMin': 12, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'orange', 'autism_score': 9, 'gut_score': 9, 'brain_score': 8,
      'tags': ['vegetarian', 'vegan', 'gluten_free', 'dairy_free'],
      'benefits': 'Beta-carotene converts to Vitamin A protecting brain cells. High fiber supports gut microbiome. Natural sweetness satisfies without sugar.',
      'autismNote': 'Bright orange color engaging. Naturally sweet satisfies sweet cravings without processed sugar. Easy to eat.',
    },
    {
      'name': 'Fruit Curd Bowl', 'category': 'snack', 'time': '10:30 AM',
      'emoji': '🍓', 'calories': 145, 'protein': 7.0, 'carbs': 20.0, 'fat': 3.5,
      'fiber': 1.5, 'omega3': 0.1, 'calcium': 200, 'iron': 0.3, 'vitaminD': 0.5, 'choline': 20.0,
      'ingredients': ['Fresh homemade curd 100g', 'Chopped banana 2 tbsp', 'Pomegranate seeds 1 tbsp', 'Honey 1/4 tsp'],
      'nutrients': ['Probiotics', 'Calcium', 'Vitamin C', 'Antioxidants', 'Protein'],
      'allergens': ['dairy'], 'ageMin': 12, 'ageMax': 60, 'texture': 'smooth',
      'sensoryColor': 'white with colors', 'autism_score': 9, 'gut_score': 10, 'brain_score': 7,
      'tags': ['vegetarian'],
      'benefits': 'Homemade curd probiotics (Lactobacillus) directly improve gut microbiome linked to reduced autism behaviors. Calcium critical for neurotransmitter release.',
      'autismNote': 'Smooth cool texture preferred in many autistic children. Consistent white base with colorful fruits — introduce slowly.',
    },
    // ── LUNCH ─────────────────────────────────────────────────────────────────
    {
      'name': 'Moong Dal Khichdi', 'category': 'lunch', 'time': '1:00 PM',
      'emoji': '🫕', 'calories': 330, 'protein': 12.0, 'carbs': 54.0, 'fat': 7.5,
      'fiber': 4.5, 'omega3': 0.2, 'calcium': 55, 'iron': 3.0, 'vitaminD': 0.0, 'choline': 30.0,
      'ingredients': ['Rice 70g', 'Yellow moong dal 40g', 'Carrot diced 2 tbsp', 'Beans 2 tbsp', 'Spinach 1 tbsp', 'Turmeric 1/4 tsp', 'Cumin seeds 1/4 tsp', 'Ghee 1 tsp', 'Salt minimal'],
      'nutrients': ['Folate', 'Protein', 'Iron', 'Fiber', 'Zinc', 'Vitamin A', 'Magnesium'],
      'allergens': [], 'ageMin': 12, 'ageMax': 60, 'texture': 'mushy',
      'sensoryColor': 'golden yellow', 'autism_score': 10, 'gut_score': 9, 'brain_score': 9,
      'tags': ['vegetarian', 'vegan', 'gluten_free', 'dairy_free'],
      'benefits': 'Complete protein with all essential amino acids. Folate from lentils prevents neural tube defects. Iron supports dopamine production. Zinc deficiency corrected by regular consumption.',
      'autismNote': 'Uniform soft texture = maximum acceptance. Golden color from turmeric is familiar. One-pot meal minimizes mealtime transitions.',
    },
    {
      'name': 'Salmon Rice Bowl', 'category': 'lunch', 'time': '1:00 PM',
      'emoji': '🐟', 'calories': 410, 'protein': 24.0, 'carbs': 48.0, 'fat': 13.0,
      'fiber': 2.0, 'omega3': 2.2, 'calcium': 50, 'iron': 2.0, 'vitaminD': 12.0, 'choline': 200.0,
      'ingredients': ['Salmon fillet 80g (boneless, soft cooked)', 'White rice 80g', 'Steamed carrot 2 tbsp', 'Steamed broccoli 2 tbsp', 'Lemon juice 1/4 tsp', 'Olive oil 1/2 tsp'],
      'nutrients': ['DHA/EPA Omega-3', 'Vitamin D', 'Protein', 'Selenium', 'Choline', 'Vitamin B12'],
      'allergens': ['fish'], 'ageMin': 18, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'pink + white', 'autism_score': 10, 'gut_score': 6, 'brain_score': 10,
      'tags': ['gluten_free', 'dairy_free'],
      'benefits': '#1 brain food for autistic children. DHA omega-3 constitutes 20% of brain fat. Multiple RCTs show omega-3 reduces hyperactivity, improves attention and social interaction.',
      'autismNote': 'Introduce with familiar rice. Mild lemon removes strong fish smell. Soft flaky texture easy to eat.',
    },
    {
      'name': 'Rajma Brown Rice', 'category': 'lunch', 'time': '1:00 PM',
      'emoji': '🫘', 'calories': 380, 'protein': 14.5, 'carbs': 62.0, 'fat': 7.0,
      'fiber': 8.5, 'omega3': 0.3, 'calcium': 65, 'iron': 4.5, 'vitaminD': 0.0, 'choline': 55.0,
      'ingredients': ['Kidney beans (rajma) 70g (soaked overnight, pressure cooked)', 'Brown rice 70g', 'Onion 2 tbsp', 'Tomato 1 small', 'Ghee 1 tsp', 'Cumin, turmeric, coriander'],
      'nutrients': ['Iron', 'Folate', 'Fiber', 'Potassium', 'Plant protein', 'Zinc'],
      'allergens': [], 'ageMin': 24, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'red brown', 'autism_score': 8, 'gut_score': 10, 'brain_score': 8,
      'tags': ['vegetarian', 'vegan', 'gluten_free', 'dairy_free'],
      'benefits': 'Highest fiber content — optimal prebiotic for gut microbiome. Highest iron among legumes supporting dopamine pathways. Resistant starch feeds Bifidobacterium associated with autism improvement.',
      'autismNote': 'Well-cooked soft beans easy to eat. Familiar North Indian food. Mash lightly for young children.',
    },
    {
      'name': 'Palak Paneer with Roti', 'category': 'lunch', 'time': '1:00 PM',
      'emoji': '🥬', 'calories': 370, 'protein': 16.0, 'carbs': 40.0, 'fat': 16.0,
      'fiber': 4.5, 'omega3': 0.3, 'calcium': 250, 'iron': 5.0, 'vitaminD': 0.0, 'choline': 40.0,
      'ingredients': ['Paneer 70g', 'Spinach (palak) 80g', 'Whole wheat roti 1.5', 'Ghee 1 tsp', 'Tomato 1 small', 'Salt minimal'],
      'nutrients': ['Iron', 'Calcium', 'Folate', 'Vitamin K', 'Protein', 'Vitamin A'],
      'allergens': ['dairy', 'gluten'], 'ageMin': 24, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'green', 'autism_score': 9, 'gut_score': 7, 'brain_score': 9,
      'tags': ['vegetarian'],
      'benefits': 'Spinach highest iron + folate. Paneer provides calcium + protein. Vitamin K activates proteins needed for brain development.',
      'autismNote': 'Green color from spinach provides phytochemicals. Can blend spinach for children averse to green chunks.',
    },
    {
      'name': 'Curd Rice with Pomegranate', 'category': 'lunch', 'time': '1:00 PM',
      'emoji': '🍚', 'calories': 280, 'protein': 8.5, 'carbs': 45.0, 'fat': 7.0,
      'fiber': 1.5, 'omega3': 0.1, 'calcium': 190, 'iron': 0.8, 'vitaminD': 0.3, 'choline': 20.0,
      'ingredients': ['Cooked rice 80g', 'Fresh curd 80g', 'Pomegranate seeds 2 tbsp', 'Mustard seeds 1/4 tsp', 'Curry leaves 3-4', 'Ghee 1/2 tsp', 'Salt minimal'],
      'nutrients': ['Probiotics', 'Calcium', 'Antioxidants', 'Vitamin B12', 'Potassium'],
      'allergens': ['dairy'], 'ageMin': 12, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'white with red specks', 'autism_score': 9, 'gut_score': 10, 'brain_score': 7,
      'tags': ['vegetarian', 'gluten_free'],
      'benefits': 'Probiotic curd is most effective gut health food. Cool temperature soothing. Pomegranate antioxidants protect neural cells.',
      'autismNote': 'Light, easy to eat, familiar. Cool temperature preferred by many autistic children.',
    },
    {
      'name': 'Chicken Dal Rice', 'category': 'lunch', 'time': '1:00 PM',
      'emoji': '🍗', 'calories': 430, 'protein': 28.0, 'carbs': 50.0, 'fat': 11.0,
      'fiber': 3.0, 'omega3': 0.3, 'calcium': 45, 'iron': 3.5, 'vitaminD': 1.0, 'choline': 120.0,
      'ingredients': ['Chicken breast 80g (boiled, shredded fine)', 'Rice 70g', 'Toor dal 40g', 'Tomato 1 small', 'Turmeric 1/4 tsp', 'Ghee 1 tsp', 'Salt minimal'],
      'nutrients': ['Complete protein', 'Vitamin B12', 'Zinc', 'Iron', 'Niacin', 'Selenium'],
      'allergens': [], 'ageMin': 18, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'golden', 'autism_score': 9, 'gut_score': 7, 'brain_score': 9,
      'tags': ['gluten_free', 'dairy_free'],
      'benefits': 'Complete protein provides all amino acids for neurotransmitter synthesis. B12 critical for myelin formation. Zinc reduces inflammation.',
      'autismNote': 'Shredded chicken mixes invisibly with rice dal. Familiar flavors. Gradual protein introduction.',
    },
    // ── EVENING SNACK ─────────────────────────────────────────────────────────
    {
      'name': 'Steamed Corn & Carrot', 'category': 'evening_snack', 'time': '4:30 PM',
      'emoji': '🌽', 'calories': 110, 'protein': 3.5, 'carbs': 22.0, 'fat': 1.5,
      'fiber': 3.5, 'omega3': 0.1, 'calcium': 20, 'iron': 0.5, 'vitaminD': 0.0, 'choline': 10.0,
      'ingredients': ['Sweet corn kernels 60g (steamed)', 'Carrot cubes 40g (steamed soft)', 'Lemon juice few drops', 'Salt minimal'],
      'nutrients': ['Vitamin A', 'Lutein', 'Fiber', 'Antioxidants', 'Vitamin C'],
      'allergens': [], 'ageMin': 18, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'yellow + orange', 'autism_score': 8, 'gut_score': 8, 'brain_score': 7,
      'tags': ['vegetarian', 'vegan', 'gluten_free', 'dairy_free'],
      'benefits': 'Lutein from corn protects retina and brain neurons. Beta-carotene from carrot converts to Vitamin A supporting brain.',
      'autismNote': 'Bright colors engaging without being overwhelming. Finger food developing fine motor skills.',
    },
    {
      'name': 'Boiled Egg & Cucumber Sticks', 'category': 'evening_snack', 'time': '4:30 PM',
      'emoji': '🥚', 'calories': 125, 'protein': 8.5, 'carbs': 4.0, 'fat': 6.5,
      'fiber': 0.5, 'omega3': 0.3, 'calcium': 30, 'iron': 1.2, 'vitaminD': 1.5, 'choline': 145.0,
      'ingredients': ['Boiled egg 1 (peeled, sliced)', 'Cucumber 6-7 sticks', 'Salt + pepper minimal', 'Lemon juice optional'],
      'nutrients': ['Choline', 'Protein', 'Vitamin D', 'Hydration', 'Selenium'],
      'allergens': ['egg'], 'ageMin': 12, 'ageMax': 60, 'texture': 'soft + crunchy',
      'sensoryColor': 'white + green', 'autism_score': 9, 'gut_score': 5, 'brain_score': 9,
      'tags': ['vegetarian', 'gluten_free', 'dairy_free'],
      'benefits': 'High choline in egg critical for brain. Cucumber provides hydration. Different textures provide sensory stimulation.',
      'autismNote': 'Two distinct textures — soft egg and crunchy cucumber. Sensory variety in snack can expand food acceptance.',
    },
    {
      'name': 'Mango Smoothie', 'category': 'evening_snack', 'time': '4:30 PM',
      'emoji': '🥭', 'calories': 150, 'protein': 4.5, 'carbs': 28.0, 'fat': 2.0,
      'fiber': 1.5, 'omega3': 0.1, 'calcium': 150, 'iron': 0.3, 'vitaminD': 0.3, 'choline': 15.0,
      'ingredients': ['Ripe mango 80g', 'Curd 60g', 'Milk 50ml', 'Cardamom pinch'],
      'nutrients': ['Vitamin A', 'Probiotics', 'Calcium', 'Vitamin C', 'Folate'],
      'allergens': ['dairy'], 'ageMin': 12, 'ageMax': 60, 'texture': 'smooth liquid',
      'sensoryColor': 'bright yellow', 'autism_score': 9, 'gut_score': 9, 'brain_score': 8,
      'tags': ['vegetarian', 'gluten_free'],
      'benefits': 'Mango = highest Vitamin A fruit supporting brain and immunity. Curd provides probiotics. Naturally sweet — reduces processed sugar cravings.',
      'autismNote': 'Bright yellow highly engaging. Sweet familiar taste. Smooth consistency for texture-sensitive children.',
    },
    {
      'name': 'Sesame Laddoo', 'category': 'evening_snack', 'time': '4:30 PM',
      'emoji': '🟤', 'calories': 135, 'protein': 4.0, 'carbs': 16.0, 'fat': 7.0,
      'fiber': 1.5, 'omega3': 0.3, 'calcium': 180, 'iron': 2.5, 'vitaminD': 0.0, 'choline': 8.0,
      'ingredients': ['White sesame seeds 25g (dry roasted)', 'Jaggery 10g', 'Ghee 1/4 tsp'],
      'nutrients': ['Calcium', 'Iron', 'Zinc', 'Magnesium', 'Selenium', 'Healthy fats'],
      'allergens': [], 'ageMin': 24, 'ageMax': 60, 'texture': 'chewy',
      'sensoryColor': 'golden brown', 'autism_score': 9, 'gut_score': 6, 'brain_score': 9,
      'tags': ['vegetarian', 'vegan', 'gluten_free', 'dairy_free'],
      'benefits': 'Sesame has highest calcium density per gram. Selenium critical for antioxidant defense. Zinc and magnesium support neurotransmitter function.',
      'autismNote': 'Round ball shape consistent and predictable. Sweet from jaggery accepted. Chewy texture provides oral sensory input.',
    },
    // ── DINNER ───────────────────────────────────────────────────────────────
    {
      'name': 'Moong Dal Soup & Roti', 'category': 'dinner', 'time': '7:30 PM',
      'emoji': '🥣', 'calories': 295, 'protein': 13.0, 'carbs': 46.0, 'fat': 6.5,
      'fiber': 5.0, 'omega3': 0.3, 'calcium': 60, 'iron': 3.5, 'vitaminD': 0.0, 'choline': 35.0,
      'ingredients': ['Yellow moong dal 60g (pressure cooked, soupy)', 'Whole wheat roti 1', 'Spinach 2 tbsp blended in dal', 'Turmeric 1/4 tsp', 'Ghee 1/2 tsp', 'Lemon juice few drops'],
      'nutrients': ['Folate', 'Iron', 'Tryptophan', 'Magnesium', 'Fiber', 'Vitamin K'],
      'allergens': ['gluten', 'dairy'], 'ageMin': 12, 'ageMax': 60, 'texture': 'soft + liquid',
      'sensoryColor': 'yellow', 'autism_score': 9, 'gut_score': 9, 'brain_score': 9,
      'tags': ['vegetarian'],
      'benefits': 'Tryptophan from lentils synthesizes serotonin → melatonin promoting sleep. Magnesium activates GABA receptors calming brain. Light dinner aids sleep quality.',
      'autismNote': 'Warm soup is comforting evening food. Light meal prevents digestive discomfort disrupting sleep.',
    },
    {
      'name': 'Vegetable Khichdi', 'category': 'dinner', 'time': '7:30 PM',
      'emoji': '🫕', 'calories': 315, 'protein': 11.0, 'carbs': 52.0, 'fat': 7.0,
      'fiber': 4.0, 'omega3': 0.2, 'calcium': 50, 'iron': 2.5, 'vitaminD': 0.0, 'choline': 25.0,
      'ingredients': ['Rice 60g', 'Yellow moong dal 40g', 'Carrot 2 tbsp', 'Potato 2 tbsp', 'Peas 1 tbsp', 'Turmeric 1/4 tsp', 'Ghee 1 tsp', 'Cumin 1/4 tsp'],
      'nutrients': ['Protein', 'Iron', 'Fiber', 'Zinc', 'Magnesium', 'Vitamins'],
      'allergens': [], 'ageMin': 12, 'ageMax': 60, 'texture': 'mushy',
      'sensoryColor': 'golden', 'autism_score': 10, 'gut_score': 9, 'brain_score': 8,
      'tags': ['vegetarian', 'vegan', 'gluten_free', 'dairy_free'],
      'benefits': 'Ayurvedic comfort food. Easy digestion allows deeper sleep. Complete amino acid profile from rice + lentil. Cumin improves digestion reducing GI symptoms common in autism.',
      'autismNote': 'Most universally accepted Indian food for children. Ideal for introducing new vegetables hidden in familiar base.',
    },
    {
      'name': 'Salmon & Sweet Potato Mash', 'category': 'dinner', 'time': '7:30 PM',
      'emoji': '🐟', 'calories': 345, 'protein': 22.0, 'carbs': 32.0, 'fat': 13.0,
      'fiber': 4.5, 'omega3': 2.8, 'calcium': 45, 'iron': 1.8, 'vitaminD': 14.0, 'choline': 180.0,
      'ingredients': ['Salmon 80g (baked, no skin)', 'Sweet potato 100g (mashed)', 'Steamed broccoli 50g', 'Olive oil 1/2 tsp', 'Lemon juice 1/4 tsp'],
      'nutrients': ['DHA Omega-3', 'Vitamin D', 'Vitamin A', 'Protein', 'Potassium', 'Selenium'],
      'allergens': ['fish'], 'ageMin': 18, 'ageMax': 60, 'texture': 'soft + mashed',
      'sensoryColor': 'orange + pink', 'autism_score': 10, 'gut_score': 7, 'brain_score': 10,
      'tags': ['gluten_free', 'dairy_free'],
      'benefits': 'Evening DHA omega-3 supports overnight brain consolidation. Vitamin D regulates serotonin synthesis. Sweet potato tryptophan converted to melatonin for sleep.',
      'autismNote': 'Soft mashed dinner reduces evening fatigue of chewing. Omega-3 most critical nutrient for autism — give daily if possible.',
    },
    {
      'name': 'Pumpkin Dal', 'category': 'dinner', 'time': '7:30 PM',
      'emoji': '🎃', 'calories': 260, 'protein': 10.0, 'carbs': 44.0, 'fat': 5.0,
      'fiber': 5.5, 'omega3': 0.2, 'calcium': 55, 'iron': 3.0, 'vitaminD': 0.0, 'choline': 22.0,
      'ingredients': ['Red lentils (masoor dal) 60g', 'Pumpkin 80g (cubed)', 'Tomato 1 small', 'Turmeric 1/4 tsp', 'Ghee 1/2 tsp', 'Cumin seeds'],
      'nutrients': ['Beta-carotene', 'Iron', 'Tryptophan', 'Fiber', 'Folate', 'Potassium'],
      'allergens': [], 'ageMin': 12, 'ageMax': 60, 'texture': 'soft',
      'sensoryColor': 'orange', 'autism_score': 9, 'gut_score': 9, 'brain_score': 8,
      'tags': ['vegetarian', 'vegan', 'gluten_free', 'dairy_free'],
      'benefits': 'Pumpkin tryptophan + beta-carotene supports serotonin production and sleep. Red lentils folate prevents DNA errors. High fiber feeds gut bacteria linked to autism improvement.',
      'autismNote': 'Sweet mild pumpkin flavor widely accepted. Orange color naturally vibrant. Soft texture easy digestion for sleep.',
    },
    {
      'name': 'Chicken Vegetable Soup', 'category': 'dinner', 'time': '7:30 PM',
      'emoji': '🍲', 'calories': 275, 'protein': 20.0, 'carbs': 22.0, 'fat': 8.0,
      'fiber': 3.5, 'omega3': 0.4, 'calcium': 40, 'iron': 2.5, 'vitaminD': 0.5, 'choline': 110.0,
      'ingredients': ['Chicken 80g (boiled, shredded)', 'Carrot 40g', 'Potato 40g', 'Spinach 2 tbsp', 'Ginger small piece', 'Salt minimal'],
      'nutrients': ['Complete protein', 'Zinc', 'Collagen', 'Vitamin B12', 'Iron', 'Glycine'],
      'allergens': [], 'ageMin': 18, 'ageMax': 60, 'texture': 'liquid + soft',
      'sensoryColor': 'golden brown', 'autism_score': 9, 'gut_score': 8, 'brain_score': 9,
      'tags': ['gluten_free', 'dairy_free'],
      'benefits': 'Chicken broth contains glycine supporting gut lining and GABA inhibitory neurotransmitter. Zinc critical for immune and brain function. Collagen supports gut barrier integrity.',
      'autismNote': 'Warm soup ideal for cold evenings. Liquid base easy to consume. Gentle on sensitive digestive systems.',
    },
    // ── BEDTIME MILK ──────────────────────────────────────────────────────────
    {
      'name': 'Turmeric Ashwagandha Milk', 'category': 'bedtime_milk', 'time': '9:00 PM',
      'emoji': '🥛', 'calories': 130, 'protein': 5.5, 'carbs': 13.0, 'fat': 5.5,
      'fiber': 0.2, 'omega3': 0.1, 'calcium': 180, 'iron': 0.5, 'vitaminD': 2.0, 'choline': 35.0,
      'ingredients': ['Warm full cream milk 150ml', 'Turmeric 1/4 tsp', 'Ashwagandha powder 1/4 tsp (age 3+)', 'Jaggery 1/2 tsp', 'Black pepper pinch'],
      'nutrients': ['Tryptophan', 'Curcumin', 'Withanolides', 'Calcium', 'Anti-inflammatory'],
      'allergens': ['dairy'], 'ageMin': 36, 'ageMax': 60, 'texture': 'liquid',
      'sensoryColor': 'golden yellow', 'autism_score': 10, 'gut_score': 6, 'brain_score': 10,
      'tags': ['vegetarian'],
      'benefits': 'Ashwagandha withanolides reduce cortisol and anxiety. Clinical studies show ashwagandha improves social cognition and reduces behavioral problems in autistic children.',
      'autismNote': 'Evening ritual of warm milk promotes sleep routine. Autistic children thrive on predictable bedtime routines.',
    },
    {
      'name': 'Warm Milk with Saffron', 'category': 'bedtime_milk', 'time': '9:00 PM',
      'emoji': '🥛', 'calories': 125, 'protein': 5.5, 'carbs': 12.0, 'fat': 5.0,
      'fiber': 0.0, 'omega3': 0.1, 'calcium': 180, 'iron': 0.2, 'vitaminD': 2.0, 'choline': 35.0,
      'ingredients': ['Warm milk 150ml', 'Saffron 3-4 strands', 'Honey 1/2 tsp', 'Cardamom pinch'],
      'nutrients': ['Tryptophan', 'Safranal', 'Calcium', 'Antioxidants', 'Vitamin D'],
      'allergens': ['dairy'], 'ageMin': 12, 'ageMax': 60, 'texture': 'liquid',
      'sensoryColor': 'pale golden', 'autism_score': 10, 'gut_score': 5, 'brain_score': 10,
      'tags': ['vegetarian'],
      'benefits': 'Saffron safranal acts like serotonin reuptake inhibitor naturally increasing serotonin. RCT showed saffron reduced ADHD symptoms in children.',
      'autismNote': 'Gentle golden color and floral scent calming. Bedtime routine critical — same time, same cup, same smell reduces sleep onset difficulties.',
    },
    {
      'name': 'Banana Milk Blend', 'category': 'bedtime_milk', 'time': '9:00 PM',
      'emoji': '🥤', 'calories': 175, 'protein': 6.0, 'carbs': 28.0, 'fat': 4.5,
      'fiber': 1.5, 'omega3': 0.1, 'calcium': 160, 'iron': 0.4, 'vitaminD': 2.0, 'choline': 30.0,
      'ingredients': ['Warm milk 150ml', 'Ripe banana 1/2', 'Honey 1/4 tsp', 'Nutmeg pinch (natural sedative)'],
      'nutrients': ['Tryptophan', 'Magnesium', 'Potassium', 'Calcium', 'Vitamin B6'],
      'allergens': ['dairy'], 'ageMin': 12, 'ageMax': 60, 'texture': 'smooth',
      'sensoryColor': 'pale yellow', 'autism_score': 9, 'gut_score': 7, 'brain_score': 9,
      'tags': ['vegetarian'],
      'benefits': 'Banana + milk = double tryptophan source → maximum melatonin. Magnesium activates GABA receptors inducing calm and sleep. Nutmeg small amount acts as natural sedative safely.',
      'autismNote': 'Sweet familiar taste. Smooth texture. Warm serve always — temperature consistency part of routine.',
    },
  ];

  // ── Generate meal plan ────────────────────────────────────────────────────
  List<MealModel> generateMealPlan(ChildModel child, DateTime date) {
    const categoryOrder = [
      'morning_milk', 'breakfast', 'snack',
      'lunch', 'evening_snack', 'dinner', 'bedtime_milk',
    ];
    final List<MealModel> meals = [];
    for (final category in categoryOrder) {
      final food = _selectFood(child, category, date);
      if (food == null) continue;
      meals.add(_foodToMeal(food, child, date));
    }
    return meals;
  }

  MealModel _foodToMeal(Map<String, dynamic> food, ChildModel child, DateTime date) {
    return MealModel(
      name:          food['name'],
      category:      food['category'],
      time:          food['time'],
      emoji:         food['emoji'],
      calories:      _adjustCalories(food['calories'] as int, child),
      protein:       (food['protein'] as num).toDouble(),
      carbs:         (food['carbs']   as num).toDouble(),
      fat:           (food['fat']     as num).toDouble(),
      fiber:         (food['fiber']   as num).toDouble(),
      omega3:        (food['omega3']  as num).toDouble(),
      calcium:       food['calcium']  as int,
      iron:          (food['iron']    as num).toDouble(),
      vitaminD:      (food['vitaminD'] as num).toDouble(),
      choline:       (food['choline'] as num).toDouble(),
      zinc:          0,
      magnesium:     0,
      ingredients:   List<String>.from(food['ingredients']),
      nutrients:     List<String>.from(food['nutrients']),
      scheduledDate: date,
      isRecommended: false,
      benefits:      food['benefits'],
      autismNote:    food['autismNote'],
      autismScore:   food['autism_score'] as int,
      gutScore:      food['gut_score']    as int,
      brainScore:    food['brain_score']  as int,
    );
  }

  // ── Smart food selection ──────────────────────────────────────────────────
  Map<String, dynamic>? _selectFood(ChildModel child, String category, DateTime date) {
    final ageMonths    = child.ageMonths;
    final allergens    = child.allergies.map((a) => a.toLowerCase()).toList();
    final restrictions = child.dietaryRestrictions.map((r) => r.toLowerCase()).toList();

    var candidates = _foodDatabase.where((food) {
      if (food['category'] != category) return false;
      if ((food['ageMin'] as int) > ageMonths) return false;
      if ((food['ageMax'] as int) < ageMonths) return false;
      final foodAllergens = List<String>.from(food['allergens']);
      if (foodAllergens.any((a) => allergens.contains(a))) return false;
      final name = (food['name'] as String).toLowerCase();
      if (restrictions.contains('vegetarian') || restrictions.contains('vegan')) {
        if (name.contains('chicken') || name.contains('salmon') || name.contains('fish')) return false;
      }
      if (restrictions.contains('vegan')) {
        if (name.contains('egg') || name.contains('paneer') ||
            name.contains('milk') || name.contains('curd') ||
            name.contains('ghee')) return false;
      }
      if (restrictions.contains('gluten free')) {
        final tags = List<String>.from(food['tags']);
        if (!tags.contains('gluten_free')) return false;
      }
      return true;
    }).toList();

    if (candidates.isEmpty) return null;

    final scored = candidates
        .map((food) => MapEntry(food, _scoreFood(food, child)))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final top = scored.take(3).toList();
    return top[date.day % top.length].key;
  }

  double _scoreFood(Map<String, dynamic> food, ChildModel child) {
    double score = 0;
    score += (food['autism_score'] as int) * 2.0;
    score += (food['brain_score']  as int) * 1.5;
    score += (food['gut_score']    as int) * 1.5;
    score += (food['omega3']       as num).toDouble() * 3.0;
    score += (food['iron']         as num).toDouble() * 1.0;
    score += (food['calcium']      as int)             * 0.01;
    score += (food['choline']      as num).toDouble() * 0.02;
    score += (food['protein']      as num).toDouble() * 0.5;
    if (child.bmiCategory == 'underweight') {
      score += (food['calories'] as int) * 0.015;
      score += (food['fat']      as num).toDouble() * 0.5;
    } else if (child.bmiCategory == 'overweight') {
      score -= (food['calories'] as int) * 0.008;
      score += (food['fiber']    as num).toDouble() * 1.0;
    }
    return score;
  }

  int _adjustCalories(int base, ChildModel child) {
    switch (child.bmiCategory) {
      case 'underweight': return (base * 1.20).round();
      case 'overweight':  return (base * 0.88).round();
      default:            return base;
    }
  }

  Map<String, List<MealModel>> generateWeeklyPlan(ChildModel child, DateTime startDate) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return { for (int i = 0; i < 7; i++) days[i]: generateMealPlan(child, startDate.add(Duration(days: i))) };
  }

  List<MealModel> getRecommendationsForMissed(List<MealModel> missed, ChildModel child, DateTime nextWeekDate) {
    return missed.map((meal) {
      final alternatives = _foodDatabase.where((f) =>
      f['category'] == meal.category &&
          (f['ageMin'] as int) <= child.ageMonths &&
          (f['ageMax'] as int) >= child.ageMonths &&
          f['name'] != meal.name &&
          !List<String>.from(f['allergens']).any((a) => child.allergies.map((x) => x.toLowerCase()).contains(a))
      ).toList();
      if (alternatives.isEmpty) return meal.copyWith(isRecommended: true, scheduledDate: nextWeekDate, isMissed: false);
      alternatives.sort((a, b) => _scoreFood(b, child).compareTo(_scoreFood(a, child)));
      return _foodToMeal(alternatives.first, child, nextWeekDate).copyWith(
        time: meal.time, isRecommended: true, isMissed: false,
      );
    }).toList();
  }

  Map<String, dynamic>? getFoodDetails(String foodName) {
    try {
      return _foodDatabase.firstWhere((f) => (f['name'] as String).toLowerCase() == foodName.toLowerCase());
    } catch (_) { return null; }
  }

  List<Map<String, dynamic>> getFoodsByCategory(String category) =>
      _foodDatabase.where((f) => f['category'] == category).toList();

  List<Map<String, dynamic>> getTopAutismFoods({int limit = 10}) {
    final sorted = List<Map<String, dynamic>>.from(_foodDatabase)
      ..sort((a, b) => (b['autism_score'] as int).compareTo(a['autism_score'] as int));
    return sorted.take(limit).toList();
  }
}
