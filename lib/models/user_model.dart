class UserModel {
  final String? id;
  final String name;
  final String email;
  final String? phone;
  final String role;
  final int? age;
  final double? weight;
  final double? height;
  final String? gender;
  final List<String> allergies;
  final List<String> dietaryPreferences;
  final String? profileImage;
  final String? token;
  final DateTime? createdAt;

  UserModel({
    this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
    this.age,
    this.weight,
    this.height,
    this.gender,
    this.allergies = const [],
    this.dietaryPreferences = const [],
    this.profileImage,
    this.token,
    this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id:                 json['_id'] ?? json['id'],
    name:               json['name'] ?? '',
    email:              json['email'] ?? '',
    phone:              json['phone'],
    role:               json['role'] ?? 'parent',
    age:                json['age'],
    weight:             (json['weight'] as num?)?.toDouble(),
    height:             (json['height'] as num?)?.toDouble(),
    gender:             json['gender'],
    allergies:          List<String>.from(json['allergies'] ?? []),
    dietaryPreferences: List<String>.from(json['dietaryPreferences'] ?? []),
    profileImage:       json['profileImage'],
    token:              json['token'],
    createdAt:          json['createdAt'] != null
        ? DateTime.parse(json['createdAt']) : null,
  );

  Map<String, dynamic> toJson() => {
    if (id != null) '_id': id,
    'name':               name,
    'email':              email,
    if (phone != null) 'phone': phone,
    'role':               role,
    if (age != null) 'age': age,
    if (weight != null) 'weight': weight,
    if (height != null) 'height': height,
    if (gender != null) 'gender': gender,
    'allergies':          allergies,
    'dietaryPreferences': dietaryPreferences,
    if (profileImage != null) 'profileImage': profileImage,
  };

  UserModel copyWith({
    String? id, String? name, String? email, String? phone,
    String? role, int? age, double? weight, double? height,
    String? gender, List<String>? allergies,
    List<String>? dietaryPreferences, String? profileImage, String? token,
  }) => UserModel(
    id:                 id                 ?? this.id,
    name:               name               ?? this.name,
    email:              email              ?? this.email,
    phone:              phone              ?? this.phone,
    role:               role               ?? this.role,
    age:                age                ?? this.age,
    weight:             weight             ?? this.weight,
    height:             height             ?? this.height,
    gender:             gender             ?? this.gender,
    allergies:          allergies          ?? this.allergies,
    dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
    profileImage:       profileImage       ?? this.profileImage,
    token:              token              ?? this.token,
    createdAt:          createdAt,
  );
}