class MedicationModel {
  final String?      id;
  final String       name;
  final String       dosage;
  final String       frequency;
  final List<String> times;
  final String       type;
  final String       emoji;
  final bool         isActive;
  final String?      notes;
  final DateTime?    startDate;
  final DateTime?    endDate;
  final List<DateTime> takenAt;

  // Feature 2: Scanner
  final String? photoUrl;
  final String? barcode;

  // Feature 3: Analytics
  final double  adherenceScore;
  final List<Map<String, dynamic>> takenHistory;

  // Feature 4: Dosage Calculator
  final double? weightKg;
  final String? dosageUnit;
  final double? dosagePerKg;

  // Feature 5: Prescription
  final String?   prescriptionId;
  final String?   prescriptionUrl;
  final String?   doctorName;
  final DateTime? prescribedDate;

  // Feature 6: Refill Tracker
  final int?      totalQuantity;
  final int?      remainingQuantity;
  final int?      refillAlertAt;
  final DateTime? lastRefillDate;

  // Feature 1: AI Suggested
  final bool    isAISuggested;
  final String? aiReason;
  final String? category;
  final int?    priorityScore;

  // Feature 8: Natural Alternatives
  final String?      naturalAlternative;
  final List<String> foodSources;
  final String?      sideEffects;

  MedicationModel({
    this.id,
    required this.name,
    required this.dosage,
    required this.frequency,
    this.times               = const [],
    this.type                = 'tablet',
    this.emoji               = '💊',
    this.isActive            = true,
    this.notes,
    this.startDate,
    this.endDate,
    this.takenAt             = const [],
    this.photoUrl,
    this.barcode,
    this.adherenceScore      = 0.0,
    this.takenHistory        = const [],
    this.weightKg,
    this.dosageUnit,
    this.dosagePerKg,
    this.prescriptionId,
    this.prescriptionUrl,
    this.doctorName,
    this.prescribedDate,
    this.totalQuantity,
    this.remainingQuantity,
    this.refillAlertAt,
    this.lastRefillDate,
    this.isAISuggested       = false,
    this.aiReason,
    this.category,
    this.priorityScore,
    this.naturalAlternative,
    this.foodSources         = const [],
    this.sideEffects,
  });

  bool get isTakenToday {
    final today = DateTime.now();
    return takenAt.any((t) =>
    t.year == today.year && t.month == today.month && t.day == today.day);
  }

  bool get needsRefill =>
      remainingQuantity != null &&
          refillAlertAt     != null &&
          remainingQuantity! <= refillAlertAt!;

  bool get isExpired => endDate != null && DateTime.now().isAfter(endDate!);

  int get takenLast7Days {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return takenAt.where((t) => t.isAfter(cutoff)).length;
  }

  int get takenLast30Days {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    return takenAt.where((t) => t.isAfter(cutoff)).length;
  }

  double get weeklyAdherence {
    if (times.isEmpty) return 0.0;
    final expected = times.length * 7;
    return expected == 0 ? 0 : (takenLast7Days / expected).clamp(0.0, 1.0);
  }

  String get refillStatus {
    if (remainingQuantity == null) return 'unknown';
    if (remainingQuantity! <= 0)   return 'empty';
    if (needsRefill)               return 'low';
    return 'ok';
  }

  MedicationModel copyWith({
    String? id, String? name, String? dosage, String? frequency,
    List<String>? times, String? type, String? emoji, bool? isActive,
    String? notes, DateTime? startDate, DateTime? endDate,
    List<DateTime>? takenAt, String? photoUrl, String? barcode,
    double? adherenceScore, List<Map<String, dynamic>>? takenHistory,
    double? weightKg, String? dosageUnit, double? dosagePerKg,
    String? prescriptionId, String? prescriptionUrl, String? doctorName,
    DateTime? prescribedDate, int? totalQuantity, int? remainingQuantity,
    int? refillAlertAt, DateTime? lastRefillDate, bool? isAISuggested,
    String? aiReason, String? category, int? priorityScore,
    String? naturalAlternative, List<String>? foodSources, String? sideEffects,
  }) =>
      MedicationModel(
        id: id ?? this.id, name: name ?? this.name,
        dosage: dosage ?? this.dosage, frequency: frequency ?? this.frequency,
        times: times ?? this.times, type: type ?? this.type,
        emoji: emoji ?? this.emoji, isActive: isActive ?? this.isActive,
        notes: notes ?? this.notes, startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate, takenAt: takenAt ?? this.takenAt,
        photoUrl: photoUrl ?? this.photoUrl, barcode: barcode ?? this.barcode,
        adherenceScore: adherenceScore ?? this.adherenceScore,
        takenHistory: takenHistory ?? this.takenHistory,
        weightKg: weightKg ?? this.weightKg, dosageUnit: dosageUnit ?? this.dosageUnit,
        dosagePerKg: dosagePerKg ?? this.dosagePerKg,
        prescriptionId: prescriptionId ?? this.prescriptionId,
        prescriptionUrl: prescriptionUrl ?? this.prescriptionUrl,
        doctorName: doctorName ?? this.doctorName,
        prescribedDate: prescribedDate ?? this.prescribedDate,
        totalQuantity: totalQuantity ?? this.totalQuantity,
        remainingQuantity: remainingQuantity ?? this.remainingQuantity,
        refillAlertAt: refillAlertAt ?? this.refillAlertAt,
        lastRefillDate: lastRefillDate ?? this.lastRefillDate,
        isAISuggested: isAISuggested ?? this.isAISuggested,
        aiReason: aiReason ?? this.aiReason, category: category ?? this.category,
        priorityScore: priorityScore ?? this.priorityScore,
        naturalAlternative: naturalAlternative ?? this.naturalAlternative,
        foodSources: foodSources ?? this.foodSources,
        sideEffects: sideEffects ?? this.sideEffects,
      );

  factory MedicationModel.fromJson(Map<String, dynamic> json) => MedicationModel(
    id: json['_id'] ?? json['id'],
    name: json['name'] ?? '',
    dosage: json['dosage'] ?? '',
    frequency: json['frequency'] ?? 'daily',
    times: List<String>.from(json['times'] ?? []),
    type: json['type'] ?? 'tablet',
    emoji: json['emoji'] ?? '💊',
    isActive: json['isActive'] ?? true,
    notes: json['notes'],
    startDate: json['startDate'] != null ? DateTime.parse(json['startDate']) : null,
    endDate:   json['endDate']   != null ? DateTime.parse(json['endDate'])   : null,
    takenAt: (json['takenAt'] as List? ?? []).map((e) => DateTime.parse(e)).toList(),
    photoUrl: json['photoUrl'],
    barcode:  json['barcode'],
    adherenceScore: (json['adherenceScore'] ?? 0.0).toDouble(),
    takenHistory: List<Map<String, dynamic>>.from(json['takenHistory'] ?? []),
    weightKg:    json['weightKg']   != null ? (json['weightKg']).toDouble()   : null,
    dosageUnit:  json['dosageUnit'],
    dosagePerKg: json['dosagePerKg'] != null ? (json['dosagePerKg']).toDouble() : null,
    prescriptionId:  json['prescriptionId'],
    prescriptionUrl: json['prescriptionUrl'],
    doctorName:      json['doctorName'],
    prescribedDate:  json['prescribedDate'] != null ? DateTime.parse(json['prescribedDate']) : null,
    totalQuantity:    json['totalQuantity'],
    remainingQuantity: json['remainingQuantity'],
    refillAlertAt:    json['refillAlertAt'],
    lastRefillDate:   json['lastRefillDate'] != null ? DateTime.parse(json['lastRefillDate']) : null,
    isAISuggested:   json['isAISuggested'] ?? false,
    aiReason:        json['aiReason'],
    category:        json['category'],
    priorityScore:   json['priorityScore'],
    naturalAlternative: json['naturalAlternative'],
    foodSources: List<String>.from(json['foodSources'] ?? []),
    sideEffects: json['sideEffects'],
  );

  Map<String, dynamic> toJson() => {
    if (id != null) '_id': id,
    'name': name, 'dosage': dosage, 'frequency': frequency,
    'times': times, 'type': type, 'emoji': emoji, 'isActive': isActive,
    if (notes != null) 'notes': notes,
    'startDate': startDate?.toIso8601String(),
    'endDate':   endDate?.toIso8601String(),
    'takenAt': takenAt.map((e) => e.toIso8601String()).toList(),
    if (photoUrl != null) 'photoUrl': photoUrl,
    if (barcode  != null) 'barcode':  barcode,
    'adherenceScore': adherenceScore,
    'takenHistory':   takenHistory,
    if (weightKg    != null) 'weightKg':    weightKg,
    if (dosageUnit  != null) 'dosageUnit':  dosageUnit,
    if (dosagePerKg != null) 'dosagePerKg': dosagePerKg,
    if (prescriptionId  != null) 'prescriptionId':  prescriptionId,
    if (prescriptionUrl != null) 'prescriptionUrl': prescriptionUrl,
    if (doctorName      != null) 'doctorName':      doctorName,
    if (prescribedDate  != null) 'prescribedDate':  prescribedDate!.toIso8601String(),
    if (totalQuantity     != null) 'totalQuantity':     totalQuantity,
    if (remainingQuantity != null) 'remainingQuantity': remainingQuantity,
    if (refillAlertAt     != null) 'refillAlertAt':     refillAlertAt,
    if (lastRefillDate    != null) 'lastRefillDate':    lastRefillDate!.toIso8601String(),
    'isAISuggested': isAISuggested,
    if (aiReason      != null) 'aiReason':      aiReason,
    if (category      != null) 'category':      category,
    if (priorityScore != null) 'priorityScore': priorityScore,
    if (naturalAlternative != null) 'naturalAlternative': naturalAlternative,
    'foodSources': foodSources,
    if (sideEffects != null) 'sideEffects': sideEffects,
  };
}
