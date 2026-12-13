class Equipment {
  final int? id;
  final String name;
  final double tareWeightKg;
  final String category; // 'Barbell', 'Machine', 'Free Weight'

  const Equipment({
    this.id,
    required this.name,
    required this.tareWeightKg,
    required this.category,
  });

  Equipment copyWith({
    int? id,
    String? name,
    double? tareWeightKg,
    String? category,
  }) {
    return Equipment(
      id: id ?? this.id,
      name: name ?? this.name,
      tareWeightKg: tareWeightKg ?? this.tareWeightKg,
      category: category ?? this.category,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'tare_weight_kg': tareWeightKg,
      'category': category,
    };
  }

  factory Equipment.fromMap(Map<String, dynamic> map) {
    return Equipment(
      id: map['id'] as int?,
      name: map['name'] as String,
      tareWeightKg: (map['tare_weight_kg'] as num).toDouble(),
      category: map['category'] as String,
    );
  }
}

class WeightPlate {
  final int? id;
  final double weightKg;
  final int countAvailable; // Jumlah keping yang tersedia di gym

  const WeightPlate({
    this.id,
    required this.weightKg,
    required this.countAvailable,
  });

  WeightPlate copyWith({
    int? id,
    double? weightKg,
    int? countAvailable,
  }) {
    return WeightPlate(
      id: id ?? this.id,
      weightKg: weightKg ?? this.weightKg,
      countAvailable: countAvailable ?? this.countAvailable,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'weight_kg': weightKg,
      'count_available': countAvailable,
    };
  }

  factory WeightPlate.fromMap(Map<String, dynamic> map) {
    return WeightPlate(
      id: map['id'] as int?,
      weightKg: (map['weight_kg'] as num).toDouble(),
      countAvailable: map['count_available'] as int,
    );
  }
}