class MedicationHistoryEntry {
  final String    medicationId;
  final String    medicationName;
  final String    emoji;
  final String    dosage;
  final String    type;
  final String?   category;
  final bool      isAISuggested;
  final DateTime  takenAt;
  final String    givenBy;
  final String?   note;
  final String?   mood;

  MedicationHistoryEntry({
    required this.medicationId,
    required this.medicationName,
    required this.emoji,
    required this.dosage,
    required this.type,
    this.category,
    this.isAISuggested = false,
    required this.takenAt,
    this.givenBy       = 'parent',
    this.note,
    this.mood,
  });

  String get formattedTime {
    final h = takenAt.hour.toString().padLeft(2, '0');
    final m = takenAt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get formattedDate {
    final now       = DateTime.now();
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    if (takenAt.year == now.year && takenAt.month == now.month && takenAt.day == now.day) {
      return 'Today';
    }
    if (takenAt.year == yesterday.year && takenAt.month == yesterday.month && takenAt.day == yesterday.day) {
      return 'Yesterday';
    }
    return '${takenAt.day} ${_monthName(takenAt.month)} ${takenAt.year}';
  }

  String get dateKey =>
      '${takenAt.year}-${takenAt.month.toString().padLeft(2, '0')}-${takenAt.day.toString().padLeft(2, '0')}';

  String _monthName(int m) =>
      ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][m - 1];

  factory MedicationHistoryEntry.fromJson(Map<String, dynamic> json) =>
      MedicationHistoryEntry(
        medicationId:   json['medicationId']   ?? '',
        medicationName: json['medicationName'] ?? json['name'] ?? '',
        emoji:          json['emoji']          ?? '💊',
        dosage:         json['dosage']         ?? '',
        type:           json['type']           ?? 'tablet',
        category:       json['category'],
        isAISuggested:  json['isAISuggested']  ?? false,
        takenAt:        json['takenAt'] != null
            ? DateTime.parse(json['takenAt']) : DateTime.now(),
        givenBy: json['givenBy'] ?? 'parent',
        note:    json['note'],
        mood:    json['mood'],
      );

  Map<String, dynamic> toJson() => {
    'medicationId':   medicationId,
    'medicationName': medicationName,
    'emoji':          emoji,
    'dosage':         dosage,
    'type':           type,
    if (category != null) 'category': category,
    'isAISuggested':  isAISuggested,
    'takenAt':        takenAt.toIso8601String(),
    'givenBy':        givenBy,
    if (note != null) 'note': note,
    if (mood != null) 'mood': mood,
  };
}

// ── Full history response model ────────────────────────────────────────────

class MedicationHistoryResponse {
  final List<MedicationHistoryEntry>              history;
  final Map<String, List<MedicationHistoryEntry>> grouped;
  final int    totalEvents;
  final int    page;
  final int    totalPages;

  MedicationHistoryResponse({
    required this.history,
    required this.grouped,
    required this.totalEvents,
    required this.page,
    required this.totalPages,
  });

  factory MedicationHistoryResponse.fromJson(Map<String, dynamic> json) {
    final historyList = (json['history'] as List? ?? [])
        .map((e) => MedicationHistoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();

    // Build grouped map
    final Map<String, List<MedicationHistoryEntry>> grouped = {};
    final rawGrouped = json['grouped'] as Map<String, dynamic>? ?? {};
    rawGrouped.forEach((key, value) {
      grouped[key] = (value as List)
          .map((e) => MedicationHistoryEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    });

    return MedicationHistoryResponse(
      history:     historyList,
      grouped:     grouped,
      totalEvents: json['totalEvents'] ?? historyList.length,
      page:        json['page']        ?? 1,
      totalPages:  json['totalPages']  ?? 1,
    );
  }

  // Group locally if grouped map is empty
  Map<String, List<MedicationHistoryEntry>> get groupedLocal {
    if (grouped.isNotEmpty) return grouped;
    final Map<String, List<MedicationHistoryEntry>> result = {};
    for (final entry in history) {
      result.putIfAbsent(entry.dateKey, () => []).add(entry);
    }
    return result;
  }

  int get totalDays => groupedLocal.keys.length;
}

// ── Medication stats per-day model ────────────────────────────────────────

class DailyAdherenceData {
  final DateTime date;
  final int      taken;
  final int      total;
  final double   adherence;
  final String   dayName;

  DailyAdherenceData({
    required this.date,
    required this.taken,
    required this.total,
    required this.adherence,
    required this.dayName,
  });

  String get percentLabel => '${(adherence * 100).round()}%';

  factory DailyAdherenceData.fromJson(Map<String, dynamic> json) =>
      DailyAdherenceData(
        date:      DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
        taken:     json['taken']     ?? 0,
        total:     json['total']     ?? 0,
        adherence: (json['adherence'] ?? 0.0).toDouble(),
        dayName:   json['dayName']   ?? '',
      );
}

// ── Analytics response model ──────────────────────────────────────────────

class MedicationAnalyticsData {
  final List<DailyAdherenceData>    dailyData;
  final List<Map<String, dynamic>>  perMedStats;
  final double                      overallAdherence;
  final int                         streak;
  final int                         totalMedications;
  final int                         aiSuggestedCount;
  final Map<String, dynamic>?       summary;

  MedicationAnalyticsData({
    required this.dailyData,
    required this.perMedStats,
    required this.overallAdherence,
    required this.streak,
    required this.totalMedications,
    required this.aiSuggestedCount,
    this.summary,
  });

  factory MedicationAnalyticsData.fromJson(Map<String, dynamic> json) =>
      MedicationAnalyticsData(
        dailyData: (json['dailyData'] as List? ?? [])
            .map((e) => DailyAdherenceData.fromJson(e as Map<String, dynamic>))
            .toList(),
        perMedStats:      List<Map<String, dynamic>>.from(json['perMedStats']      ?? []),
        overallAdherence: (json['overallAdherence'] ?? 0.0).toDouble(),
        streak:           json['streak']            ?? 0,
        totalMedications: json['totalMedications']  ?? 0,
        aiSuggestedCount: json['aiSuggestedCount']  ?? 0,
        summary:          json['summary'] as Map<String, dynamic>?,
      );
}