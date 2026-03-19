class MoodModel {
  final String?       id;
  final String        childId;
  final int           moodScore;   // 1-6
  final String        moodLabel;
  final String        moodEmoji;
  final List<String>  symptoms;
  final List<String>  triggers;
  final String        notes;
  final DateTime      loggedAt;

  MoodModel({
    this.id,
    required this.childId,
    required this.moodScore,
    required this.moodLabel,
    required this.moodEmoji,
    this.symptoms = const [],
    this.triggers = const [],
    this.notes    = '',
    required this.loggedAt,
  });

  factory MoodModel.fromJson(Map<String, dynamic> json) => MoodModel(
    id:        json['_id'] ?? json['id'],
    childId:   json['childId'] ?? '',
    moodScore: json['moodScore'] ?? 3,
    moodLabel: json['moodLabel'] ?? 'Okay',
    moodEmoji: json['moodEmoji'] ?? '😐',
    symptoms:  List<String>.from(json['symptoms'] ?? []),
    triggers:  List<String>.from(json['triggers'] ?? []),
    notes:     json['notes'] ?? '',
    loggedAt:  json['loggedAt'] != null
        ? DateTime.parse(json['loggedAt'])
        : DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    if (id != null) '_id': id,
    'childId':   childId,
    'moodScore': moodScore,
    'moodLabel': moodLabel,
    'moodEmoji': moodEmoji,
    'symptoms':  symptoms,
    'triggers':  triggers,
    'notes':     notes,
    'loggedAt':  loggedAt.toIso8601String(),
  };

  // Mood color based on score
  static const List<int> moodColors = [
    0xFF90CAF9, // 1 Sad    - blue
    0xFFEF9A9A, // 2 Upset  - red
    0xFFFFCC02, // 3 Okay   - yellow
    0xFFA5D6A7, // 4 Good   - green
    0xFF80DEEA, // 5 Happy  - cyan
    0xFFCE93D8, // 6 Amazing- purple
  ];

  int get colorValue =>
      moodScore >= 1 && moodScore <= 6
          ? moodColors[moodScore - 1]
          : moodColors[2];
}