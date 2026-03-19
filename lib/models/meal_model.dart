class MealModel {
  final String? id;
  final String  name;
  final String  category;
  final String  time;
  final List<String> ingredients;
  final List<String> nutrients;
  final int     calories;
  final double  protein;
  final double  carbs;
  final double  fat;
  final double  fiber;
  final double  omega3;
  final int     calcium;
  final double  iron;
  final double  vitaminD;
  final double  choline;
  final int     zinc;
  final int     magnesium;
  final bool    isCompleted;
  final bool    isMissed;
  final DateTime? scheduledDate;
  final String? imageUrl;
  final String  emoji;
  final bool    isRecommended;
  final String? benefits;
  final String? autismNote;
  final bool    isRescheduled;
  final int     autismScore;
  final int     gutScore;
  final int     brainScore;

  MealModel({
    this.id,
    required this.name,
    required this.category,
    required this.time,
    this.ingredients   = const [],
    this.nutrients     = const [],
    this.calories      = 0,
    this.protein       = 0.0,
    this.carbs         = 0.0,
    this.fat           = 0.0,
    this.fiber         = 0.0,
    this.omega3        = 0.0,
    this.calcium       = 0,
    this.iron          = 0.0,
    this.vitaminD      = 0.0,
    this.choline       = 0.0,
    this.zinc          = 0,
    this.magnesium     = 0,
    this.isCompleted   = false,
    this.isMissed      = false,
    this.scheduledDate,
    this.imageUrl,
    this.emoji         = '🍽️',
    this.isRecommended = false,
    this.benefits,
    this.autismNote,
    this.isRescheduled = false,
    this.autismScore   = 5,
    this.gutScore      = 5,
    this.brainScore    = 5,
  });

  factory MealModel.fromJson(Map<String, dynamic> json) => MealModel(
    id:            json['_id']         ?? json['id'],
    name:          json['name']        ?? '',
    category:      json['category']    ?? 'lunch',
    time:          json['time']        ?? '',
    ingredients:   List<String>.from(json['ingredients'] ?? []),
    nutrients:     List<String>.from(json['nutrients']   ?? []),
    calories:      json['calories']    ?? 0,
    protein:       (json['protein']    ?? 0).toDouble(),
    carbs:         (json['carbs']      ?? 0).toDouble(),
    fat:           (json['fat']        ?? 0).toDouble(),
    fiber:         (json['fiber']      ?? 0).toDouble(),
    omega3:        (json['omega3']     ?? 0).toDouble(),
    calcium:       (json['calcium']    ?? 0) is int ? (json['calcium'] ?? 0) : (json['calcium'] ?? 0).toInt(),
    iron:          (json['iron']       ?? 0).toDouble(),
    vitaminD:      (json['vitaminD']   ?? 0).toDouble(),
    choline:       (json['choline']    ?? 0).toDouble(),
    zinc:          (json['zinc']       ?? 0) is int ? (json['zinc'] ?? 0) : (json['zinc'] ?? 0).toInt(),
    magnesium:     (json['magnesium']  ?? 0) is int ? (json['magnesium'] ?? 0) : (json['magnesium'] ?? 0).toInt(),
    isCompleted:   json['isCompleted'] ?? false,
    isMissed:      json['isMissed']    ?? false,
    scheduledDate: json['scheduledDate'] != null ? DateTime.parse(json['scheduledDate']) : null,
    imageUrl:      json['imageUrl'],
    emoji:         json['emoji']       ?? '🍽️',
    isRecommended: json['isRecommended'] ?? false,
    benefits:      json['benefits'],
    autismNote:    json['autismNote'],
    isRescheduled: json['isRescheduled'] ?? false,
    autismScore:   json['autism_score']  ?? 5,
    gutScore:      json['gut_score']     ?? 5,
    brainScore:    json['brain_score']   ?? 5,
  );

  Map<String, dynamic> toJson() => {
    if (id != null) '_id': id,
    'name':          name,
    'category':      category,
    'time':          time,
    'ingredients':   ingredients,
    'nutrients':     nutrients,
    'calories':      calories,
    'protein':       protein,
    'carbs':         carbs,
    'fat':           fat,
    'fiber':         fiber,
    'omega3':        omega3,
    'calcium':       calcium,
    'iron':          iron,
    'vitaminD':      vitaminD,
    'choline':       choline,
    'zinc':          zinc,
    'magnesium':     magnesium,
    'isCompleted':   isCompleted,
    'isMissed':      isMissed,
    'scheduledDate': scheduledDate?.toIso8601String(),
    'emoji':         emoji,
    'isRecommended': isRecommended,
    'isRescheduled': isRescheduled,
    if (benefits   != null) 'benefits':   benefits,
    if (autismNote != null) 'autismNote': autismNote,
    'autism_score':  autismScore,
    'gut_score':     gutScore,
    'brain_score':   brainScore,
  };

  MealModel copyWith({
    String? id, String? name, String? category, String? time,
    List<String>? ingredients, List<String>? nutrients,
    int? calories, double? protein, double? carbs, double? fat,
    double? fiber, double? omega3, int? calcium, double? iron,
    double? vitaminD, double? choline, int? zinc, int? magnesium,
    bool? isCompleted, bool? isMissed, DateTime? scheduledDate,
    String? emoji, bool? isRecommended, String? benefits,
    String? autismNote, bool? isRescheduled,
    int? autismScore, int? gutScore, int? brainScore,
  }) => MealModel(
    id:            id            ?? this.id,
    name:          name          ?? this.name,
    category:      category      ?? this.category,
    time:          time          ?? this.time,
    ingredients:   ingredients   ?? this.ingredients,
    nutrients:     nutrients     ?? this.nutrients,
    calories:      calories      ?? this.calories,
    protein:       protein       ?? this.protein,
    carbs:         carbs         ?? this.carbs,
    fat:           fat           ?? this.fat,
    fiber:         fiber         ?? this.fiber,
    omega3:        omega3        ?? this.omega3,
    calcium:       calcium       ?? this.calcium,
    iron:          iron          ?? this.iron,
    vitaminD:      vitaminD      ?? this.vitaminD,
    choline:       choline       ?? this.choline,
    zinc:          zinc          ?? this.zinc,
    magnesium:     magnesium     ?? this.magnesium,
    isCompleted:   isCompleted   ?? this.isCompleted,
    isMissed:      isMissed      ?? this.isMissed,
    scheduledDate: scheduledDate ?? this.scheduledDate,
    emoji:         emoji         ?? this.emoji,
    isRecommended: isRecommended ?? this.isRecommended,
    benefits:      benefits      ?? this.benefits,
    autismNote:    autismNote    ?? this.autismNote,
    isRescheduled: isRescheduled ?? this.isRescheduled,
    autismScore:   autismScore   ?? this.autismScore,
    gutScore:      gutScore      ?? this.gutScore,
    brainScore:    brainScore    ?? this.brainScore,
  );
}