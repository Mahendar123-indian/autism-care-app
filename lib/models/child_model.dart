class ChildModel {
  final String? id;
  final String name;
  final int ageMonths;
  final double weight;
  final double height;
  final String gender;
  final List<String> allergies;
  final List<String> dietaryRestrictions;
  final String? profileImage;
  final String? parentId;
  final DateTime? createdAt;

  ChildModel({
    this.id,
    required this.name,
    required this.ageMonths,
    required this.weight,
    required this.height,
    required this.gender,
    this.allergies = const [],
    this.dietaryRestrictions = const [],
    this.profileImage,
    this.parentId,
    this.createdAt,
  });

  int get ageYears => ageMonths ~/ 12;
  int get ageMonthsRemainder => ageMonths % 12;

  double get bmi => weight / ((height / 100) * (height / 100));

  String get bmiCategory {
    if (ageYears < 2) {
      if (bmi < 14.5) return 'underweight';
      if (bmi < 17.5) return 'normal';
      return 'overweight';
    }
    if (bmi < 14.0) return 'underweight';
    if (bmi < 17.0) return 'normal';
    return 'overweight';
  }

  String get bmiEmoji {
    switch (bmiCategory) {
      case 'underweight': return '⚠️';
      case 'overweight':  return '⚠️';
      default:            return '✅';
    }
  }

  int get dailyCalorieNeeds {
    if (ageYears <= 1) return 900;
    if (ageYears == 2) return 1000;
    if (ageYears == 3) return 1200;
    if (ageYears == 4) return 1400;
    return 1600;
  }

  int get adjustedCalorieNeeds {
    if (bmiCategory == 'underweight') return (dailyCalorieNeeds * 1.2).round();
    if (bmiCategory == 'overweight')  return (dailyCalorieNeeds * 0.85).round();
    return dailyCalorieNeeds;
  }

  double get proteinNeeds => weight * 1.1;
  int get calciumNeeds => ageYears <= 3 ? 700 : 1000;
  int get ironNeeds => ageYears <= 3 ? 7 : 10;

  String get ageDisplay {
    if (ageMonthsRemainder == 0) return '$ageYears years';
    return '$ageYears years $ageMonthsRemainder months';
  }

  factory ChildModel.fromJson(Map<String, dynamic> json) => ChildModel(
    id:                  json['_id'] ?? json['id'],
    name:                json['name'] ?? '',
    ageMonths:           json['ageMonths'] ?? 0,
    weight:              (json['weight'] ?? 0).toDouble(),
    height:              (json['height'] ?? 0).toDouble(),
    gender:              json['gender'] ?? 'male',
    allergies:           List<String>.from(json['allergies'] ?? []),
    dietaryRestrictions: List<String>.from(json['dietaryRestrictions'] ?? []),
    profileImage:        json['profileImage'],
    parentId:            json['parentId'],
    createdAt:           json['createdAt'] != null
        ? DateTime.parse(json['createdAt']) : null,
  );

  Map<String, dynamic> toJson() => {
    if (id != null) '_id': id,
    'name':                name,
    'ageMonths':           ageMonths,
    'weight':              weight,
    'height':              height,
    'gender':              gender,
    'allergies':           allergies,
    'dietaryRestrictions': dietaryRestrictions,
    if (profileImage != null) 'profileImage': profileImage,
    if (parentId != null) 'parentId': parentId,
  };

  ChildModel copyWith({
    String? id, String? name, int? ageMonths,
    double? weight, double? height, String? gender,
    List<String>? allergies, List<String>? dietaryRestrictions,
    String? profileImage, String? parentId,
  }) => ChildModel(
    id:                  id                  ?? this.id,
    name:                name                ?? this.name,
    ageMonths:           ageMonths           ?? this.ageMonths,
    weight:              weight              ?? this.weight,
    height:              height              ?? this.height,
    gender:              gender              ?? this.gender,
    allergies:           allergies           ?? this.allergies,
    dietaryRestrictions: dietaryRestrictions ?? this.dietaryRestrictions,
    profileImage:        profileImage        ?? this.profileImage,
    parentId:            parentId            ?? this.parentId,
  );
}