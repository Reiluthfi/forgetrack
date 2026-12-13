class BodyMetric {
  final int? id;
  final DateTime recordedAt;
  final double? weightKg;
  final double? waistNavelCm;
  final double? armCm;
  final double? leftArmCm;
  final double? rightArmCm;
  final String? note;

  const BodyMetric({
    this.id,
    required this.recordedAt,
    this.weightKg,
    this.waistNavelCm,
    this.armCm,
    this.leftArmCm,
    this.rightArmCm,
    this.note,
  });

  double? calculateBmi(double heightCm) {
    if (weightKg == null || heightCm <= 0) return null;
    final heightM = heightCm / 100.0;
    return weightKg! / (heightM * heightM);
  }

  BodyMetric copyWith({
    int? id,
    DateTime? recordedAt,
    double? weightKg,
    double? waistNavelCm,
    double? armCm,
    double? leftArmCm,
    double? rightArmCm,
    String? note,
  }) {
    return BodyMetric(
      id: id ?? this.id,
      recordedAt: recordedAt ?? this.recordedAt,
      weightKg: weightKg ?? this.weightKg,
      waistNavelCm: waistNavelCm ?? this.waistNavelCm,
      armCm: armCm ?? this.armCm,
      leftArmCm: leftArmCm ?? this.leftArmCm,
      rightArmCm: rightArmCm ?? this.rightArmCm,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'recorded_at': recordedAt.toIso8601String(),
      'weight_kg': weightKg,
      'waist_navel_cm': waistNavelCm,
      'arm_cm': armCm,
      'left_arm_cm': leftArmCm,
      'right_arm_cm': rightArmCm,
      'note': note,
    };
  }

  factory BodyMetric.fromMap(Map<String, dynamic> map) {
    return BodyMetric(
      id: map['id'] as int?,
      recordedAt: DateTime.parse(map['recorded_at'] as String),
      weightKg: (map['weight_kg'] as num?)?.toDouble(),
      waistNavelCm: (map['waist_navel_cm'] as num?)?.toDouble(),
      armCm: (map['arm_cm'] as num?)?.toDouble(),
      leftArmCm: (map['left_arm_cm'] as num?)?.toDouble(),
      rightArmCm: (map['right_arm_cm'] as num?)?.toDouble(),
      note: map['note'] as String?,
    );
  }
}