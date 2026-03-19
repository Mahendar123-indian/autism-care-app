import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/medication_model.dart';

class AIMedicationService {
  AIMedicationService._();
  static final AIMedicationService instance = AIMedicationService._();

  static const String _apiUrl = 'https://api.anthropic.com/v1/messages';
  static const String _model  = 'claude-sonnet-4-20250514';

  // ── AI Medication Suggestions ─────────────────────────────────────────────
  Future<List<MedicationModel>> getSuggestions({
    required int    ageMonths,
    required double weightKg,
    required String autismSeverity,    // mild, moderate, severe
    required List<String> currentMeds,
    required List<String> concerns,    // sleep, focus, behavior, digestion
  }) async {
    try {
      final prompt = '''
You are a pediatric nutrition and autism supplement expert.

Child Profile:
- Age: ${(ageMonths / 12).toStringAsFixed(1)} years (${ageMonths} months)
- Weight: ${weightKg} kg
- Autism Severity: $autismSeverity
- Current Medications: ${currentMeds.isEmpty ? 'None' : currentMeds.join(', ')}
- Primary Concerns: ${concerns.isEmpty ? 'General wellness' : concerns.join(', ')}

Generate exactly 6 personalized supplement/medication suggestions for this autistic child.
Return ONLY a valid JSON array with no extra text:
[
  {
    "name": "Vitamin D3",
    "dosage": "400 IU",
    "dosageUnit": "IU",
    "dosagePerKg": 10.0,
    "type": "drops",
    "emoji": "☀️",
    "category": "vitamin",
    "frequency": "daily",
    "times": ["08:00"],
    "priorityScore": 9,
    "aiReason": "Autism children commonly have Vitamin D deficiency which affects brain development and immune function",
    "notes": "Give with morning milk for better absorption",
    "naturalAlternative": "Sunlight exposure 20 min/day, egg yolks, fatty fish",
    "foodSources": ["Egg yolks", "Fatty fish", "Fortified milk", "Sunlight"],
    "sideEffects": "Rare at recommended doses. Avoid excessive amounts.",
    "isAISuggested": true
  }
]

Rules:
- Dosage must be precise and weight-appropriate for ${weightKg}kg child
- Flag any that should NOT be combined with current meds
- priorityScore 1-10 (10 = most important)
- Include only safe, evidence-based supplements
- Types: tablet, syrup, drops, powder, gummy
''';

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type':      'application/json',
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model':      _model,
          'max_tokens': 2000,
          'messages': [
            {'role': 'user', 'content': prompt}
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['content'][0]['text'] as String;
        final cleaned = text
            .replaceAll('```json', '')
            .replaceAll('```', '')
            .trim();
        final list = jsonDecode(cleaned) as List;
        return list.map((j) => MedicationModel.fromJson({
          ...j as Map<String, dynamic>,
          'isAISuggested': true,
          'startDate':     DateTime.now().toIso8601String(),
          'takenAt':       [],
          'takenHistory':  [],
          'adherenceScore': 0.0,
          'foodSources':   j['foodSources'] ?? [],
        })).toList();
      }
    } catch (e) {
      debugPrint('[AIMedicationService] Error: $e');
    }
    return _fallbackSuggestions(weightKg, ageMonths, concerns);
  }

  // ── Natural Remedy Suggestions ────────────────────────────────────────────
  Future<Map<String, dynamic>> getNaturalRemedies({
    required String medicationName,
    required String concern,
    required int    ageMonths,
  }) async {
    try {
      final prompt = '''
For an autistic child (age: ${(ageMonths/12).toStringAsFixed(1)} years), 
suggest natural food-based alternatives and complementary approaches for: $medicationName
Concern area: $concern

Return ONLY valid JSON:
{
  "foodAlternatives": ["Fatty fish 2x/week", "Walnuts daily", "Flaxseeds"],
  "lifestyleChanges": ["Morning sunlight", "Outdoor play", "Consistent sleep schedule"],
  "dietaryTips": ["Avoid processed foods", "Increase colorful vegetables"],
  "complementaryTherapies": ["Sensory therapy", "Music therapy"],
  "whenToUseSupplements": "Use supplements if food intake is insufficient or deficiency confirmed by blood test",
  "safetyNote": "Always consult pediatrician before stopping prescribed medications"
}
''';

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type':      'application/json',
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model':      _model,
          'max_tokens': 800,
          'messages': [{'role': 'user', 'content': prompt}],
        }),
      );

      if (response.statusCode == 200) {
        final data    = jsonDecode(response.body);
        final text    = data['content'][0]['text'] as String;
        final cleaned = text.replaceAll('```json', '').replaceAll('```', '').trim();
        return jsonDecode(cleaned) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[AIMedicationService] getNaturalRemedies error: $e');
    }
    return {
      'foodAlternatives':        ['Fatty fish', 'Eggs', 'Nuts', 'Seeds'],
      'lifestyleChanges':        ['Morning sunlight', 'Regular outdoor play'],
      'dietaryTips':             ['Reduce processed foods', 'Add colorful vegetables'],
      'complementaryTherapies':  ['Sensory therapy', 'ABA therapy'],
      'whenToUseSupplements':    'When dietary intake is insufficient',
      'safetyNote':              'Always consult your pediatrician',
    };
  }

  // ── Smart Dosage Calculation ──────────────────────────────────────────────
  Future<Map<String, dynamic>> calculateDosage({
    required String medicationName,
    required double weightKg,
    required int    ageMonths,
    required String type,
  }) async {
    try {
      final prompt = '''
Calculate the safe pediatric dosage for:
- Medication: $medicationName
- Type: $type
- Child weight: ${weightKg}kg
- Child age: ${(ageMonths/12).toStringAsFixed(1)} years

Return ONLY valid JSON:
{
  "recommendedDosage": "400 IU",
  "dosageUnit": "IU",
  "dosagePerKg": 10.0,
  "frequency": "once daily",
  "bestTime": "morning with food",
  "maxDailyDose": "1000 IU",
  "warningLevel": "safe",
  "warnings": [],
  "instructions": "Give with fatty meal for absorption",
  "overdoseSign": "Nausea, vomiting, weakness if excessive"
}
warningLevel: safe / caution / consult_doctor
''';

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type':      'application/json',
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model':      _model,
          'max_tokens': 600,
          'messages': [{'role': 'user', 'content': prompt}],
        }),
      );

      if (response.statusCode == 200) {
        final data    = jsonDecode(response.body);
        final text    = data['content'][0]['text'] as String;
        final cleaned = text.replaceAll('```json', '').replaceAll('```', '').trim();
        return jsonDecode(cleaned) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[AIMedicationService] calculateDosage error: $e');
    }
    return {
      'recommendedDosage': 'Consult pediatrician',
      'warningLevel':      'consult_doctor',
      'warnings':          ['Please consult your doctor for accurate dosage'],
    };
  }

  // ── Scan & Identify Medication ────────────────────────────────────────────
  Future<Map<String, dynamic>> identifyMedication(String medicationName) async {
    try {
      final prompt = '''
Identify this medication/supplement for an autistic child: "$medicationName"

Return ONLY valid JSON:
{
  "name": "Vitamin D3",
  "genericName": "Cholecalciferol",
  "category": "vitamin",
  "type": "drops",
  "emoji": "☀️",
  "commonDosages": ["400 IU", "800 IU", "1000 IU"],
  "usedFor": "Bone health, immunity, brain development",
  "autismBenefit": "Studies show Vitamin D deficiency is common in autism and supplementation may improve behavior and communication",
  "foodSources": ["Sunlight", "Egg yolks", "Fatty fish", "Fortified milk"],
  "naturalAlternative": "Daily sunlight exposure 15-20 minutes",
  "sideEffects": "Generally safe. Excessive amounts may cause toxicity.",
  "storageInstructions": "Store below 25°C, away from direct sunlight",
  "isRecognized": true
}
''';

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type':      'application/json',
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model':      _model,
          'max_tokens': 700,
          'messages': [{'role': 'user', 'content': prompt}],
        }),
      );

      if (response.statusCode == 200) {
        final data    = jsonDecode(response.body);
        final text    = data['content'][0]['text'] as String;
        final cleaned = text.replaceAll('```json', '').replaceAll('```', '').trim();
        return jsonDecode(cleaned) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[AIMedicationService] identifyMedication error: $e');
    }
    return {'isRecognized': false, 'name': medicationName};
  }

  // ── Drug Interaction Check ────────────────────────────────────────────────
  Future<Map<String, dynamic>> checkInteractions(List<String> medications) async {
    if (medications.length < 2) {
      return {'hasInteractions': false, 'interactions': [], 'safeToTake': true};
    }
    try {
      final prompt = '''
Check interactions between these medications/supplements for a child:
${medications.map((m) => '- $m').join('\n')}

Return ONLY valid JSON:
{
  "hasInteractions": false,
  "safeToTake": true,
  "interactions": [
    {
      "med1": "Vitamin D3",
      "med2": "Calcium",
      "severity": "minor",
      "description": "Vitamin D enhances calcium absorption - beneficial combination",
      "recommendation": "Space 2 hours apart if any GI discomfort"
    }
  ],
  "overallRisk": "low",
  "recommendations": ["Take Vitamin D with fatty foods", "Monitor calcium levels"]
}
severity: none / minor / moderate / major
overallRisk: low / medium / high
''';

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type':      'application/json',
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model':      _model,
          'max_tokens': 800,
          'messages': [{'role': 'user', 'content': prompt}],
        }),
      );

      if (response.statusCode == 200) {
        final data    = jsonDecode(response.body);
        final text    = data['content'][0]['text'] as String;
        final cleaned = text.replaceAll('```json', '').replaceAll('```', '').trim();
        return jsonDecode(cleaned) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[AIMedicationService] checkInteractions error: $e');
    }
    return {'hasInteractions': false, 'interactions': [], 'safeToTake': true};
  }

  // ── Fallback Suggestions (offline) ───────────────────────────────────────
  List<MedicationModel> _fallbackSuggestions(
      double weight, int ageMonths, List<String> concerns) {
    return [
      MedicationModel(
        name: 'Vitamin D3', dosage: '400 IU', frequency: 'daily',
        times: ['08:00'], type: 'drops', emoji: '☀️', isActive: true,
        isAISuggested: true, category: 'vitamin', priorityScore: 9,
        weightKg: weight, dosageUnit: 'IU',
        aiReason: 'Autism children commonly have Vitamin D deficiency affecting brain development',
        notes: 'Give with morning milk for better absorption',
        naturalAlternative: '15-20 min morning sunlight daily',
        foodSources: ['Egg yolks', 'Fatty fish', 'Fortified milk'],
        sideEffects: 'Rare at recommended doses',
        startDate: DateTime.now(), takenAt: [],
      ),
      MedicationModel(
        name: 'Omega-3 Fish Oil', dosage: '500mg', frequency: 'daily',
        times: ['08:00', '20:00'], type: 'syrup', emoji: '🐟', isActive: true,
        isAISuggested: true, category: 'supplement', priorityScore: 9,
        weightKg: weight, dosageUnit: 'mg',
        aiReason: 'DHA & EPA in Omega-3 support brain function, reduce inflammation, improve behavior',
        notes: 'Give with meals to avoid fishy aftertaste',
        naturalAlternative: 'Fatty fish 2-3x per week',
        foodSources: ['Salmon', 'Sardines', 'Walnuts', 'Flaxseeds'],
        sideEffects: 'May cause fishy breath or loose stools at high doses',
        startDate: DateTime.now(), takenAt: [],
      ),
      MedicationModel(
        name: 'Magnesium Glycinate', dosage: '50mg', frequency: 'daily',
        times: ['20:00'], type: 'tablet', emoji: '🌙', isActive: true,
        isAISuggested: true, category: 'mineral', priorityScore: 8,
        weightKg: weight, dosageUnit: 'mg',
        aiReason: 'Magnesium deficiency is very common in autism; helps with sleep, anxiety, and calm behavior',
        notes: 'Give before bedtime for best sleep benefits',
        naturalAlternative: 'Dark leafy greens, nuts, seeds, dark chocolate',
        foodSources: ['Spinach', 'Pumpkin seeds', 'Dark chocolate', 'Almonds'],
        sideEffects: 'May cause loose stools if dose is too high',
        startDate: DateTime.now(), takenAt: [],
      ),
      MedicationModel(
        name: 'Vitamin B6 + Magnesium', dosage: '10mg', frequency: 'daily',
        times: ['13:00'], type: 'tablet', emoji: '🧠', isActive: true,
        isAISuggested: true, category: 'vitamin', priorityScore: 8,
        weightKg: weight, dosageUnit: 'mg',
        aiReason: 'B6 combined with Magnesium is one of the most researched interventions for autism — improves language and social behavior',
        notes: 'Give with lunch, avoid evening as may cause energy',
        naturalAlternative: 'Bananas, poultry, sunflower seeds, potatoes',
        foodSources: ['Banana', 'Chicken', 'Potato', 'Sunflower seeds'],
        sideEffects: 'High doses long-term may cause nerve issues — stay at recommended dose',
        startDate: DateTime.now(), takenAt: [],
      ),
      MedicationModel(
        name: 'Zinc Sulphate', dosage: '5mg', frequency: 'daily',
        times: ['12:00'], type: 'syrup', emoji: '⚡', isActive: true,
        isAISuggested: true, category: 'mineral', priorityScore: 7,
        weightKg: weight, dosageUnit: 'mg',
        aiReason: 'Zinc plays a key role in brain development; many autistic children test low in zinc',
        notes: 'Give with food to prevent nausea',
        naturalAlternative: 'Pumpkin seeds, chickpeas, cashews, meat',
        foodSources: ['Pumpkin seeds', 'Chickpeas', 'Cashews', 'Red meat'],
        sideEffects: 'Nausea if taken on empty stomach',
        startDate: DateTime.now(), takenAt: [],
      ),
      MedicationModel(
        name: 'Probiotics', dosage: '5B CFU', frequency: 'daily',
        times: ['07:30'], type: 'powder', emoji: '🦠', isActive: true,
        isAISuggested: true, category: 'supplement', priorityScore: 7,
        weightKg: weight, dosageUnit: 'CFU',
        aiReason: 'Gut-brain connection is critical in autism; probiotics reduce GI issues, improve mood and behavior',
        notes: 'Mix in cool water or juice. Do not give with hot liquids.',
        naturalAlternative: 'Yogurt, kefir, fermented foods daily',
        foodSources: ['Yogurt', 'Kefir', 'Fermented vegetables', 'Buttermilk'],
        sideEffects: 'Mild bloating initially — usually resolves in 1 week',
        startDate: DateTime.now(), takenAt: [],
      ),
    ];
  }
}