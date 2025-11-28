// lib/models/user_profile.dart
class Profile {
  final double? heightM;
  final double? weightKg;
  final String? ageRange; // "18-39" | "40-64" | "65+"
  final String? sex; // "female" | "male" | "other" | "unknown"
  final bool? pregnant;
  final bool? athlete;
  final List<String>? knownConditions;
  final double? bmiValue;
  final String?
  bmiCategory; // underweight|healthy|overweight|obesity_class_1|_2|_3

  const Profile({
    this.heightM,
    this.weightKg,
    this.ageRange,
    this.sex,
    this.pregnant,
    this.athlete,
    this.knownConditions,
    this.bmiValue,
    this.bmiCategory,
  });

  Profile copyWith({
    double? heightM,
    double? weightKg,
    String? ageRange,
    String? sex,
    bool? pregnant,
    bool? athlete,
    List<String>? knownConditions,
    double? bmiValue,
    String? bmiCategory,
  }) {
    return Profile(
      heightM: heightM ?? this.heightM,
      weightKg: weightKg ?? this.weightKg,
      ageRange: ageRange ?? this.ageRange,
      sex: sex ?? this.sex,
      pregnant: pregnant ?? this.pregnant,
      athlete: athlete ?? this.athlete,
      knownConditions: knownConditions ?? this.knownConditions,
      bmiValue: bmiValue ?? this.bmiValue,
      bmiCategory: bmiCategory ?? this.bmiCategory,
    );
  }

  // IMPORTANT: snake_case keys
  Map<String, dynamic> toJson() => {
    'height_m': heightM,
    'weight_kg': weightKg,
    'age_range': ageRange,
    'sex': sex,
    'pregnant': pregnant,
    'athlete': athlete,
    'known_conditions': knownConditions ?? <String>[],
    'bmi_value': bmiValue,
    'bmi_category': bmiCategory,
  };

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    heightM: (json['height_m'] as num?)?.toDouble(),
    weightKg: (json['weight_kg'] as num?)?.toDouble(),
    ageRange: json['age_range'] as String?,
    sex: json['sex'] as String?,
    pregnant: json['pregnant'] as bool?,
    athlete: json['athlete'] as bool?,
    knownConditions: (json['known_conditions'] as List?)?.cast<String>(),
    bmiValue: (json['bmi_value'] as num?)?.toDouble(),
    bmiCategory: json['bmi_category'] as String?,
  );
}
