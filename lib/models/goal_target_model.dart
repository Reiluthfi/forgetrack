class GoalTarget {
  final int? id;
  final String title;
  final String targetType; // 'frequency', 'strength', 'body_metric'
  final String cycleType; // 'biweekly', 'monthly'
  final String? referenceName; // Nama latihan (untuk strength) atau 'weight'/'navel'/'arm'
  final double startValue;
  final double currentValue;
  final double targetValue;
  final String unit; // 'workouts', 'kg', 'cm'
  final DateTime startDate;
  final DateTime endDate;
  final bool isCompleted;

  const GoalTarget({
    this.id,
    required this.title,
    required this.targetType,
    required this.cycleType,
    this.referenceName,
    required this.startValue,
    required this.currentValue,
    required this.targetValue,
    required this.unit,
    required this.startDate,
    required this.endDate,
    this.isCompleted = false,
  });

  double get progressRatio {
    final totalDelta = targetValue - startValue;
    if (totalDelta == 0) return currentValue >= targetValue ? 1.0 : 0.0;
    final currentDelta = currentValue - startValue;
    return (currentDelta / totalDelta).clamp(0.0, 1.0);
  }

  int get daysRemaining {
    final diff = endDate.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  GoalTarget copyWith({
    int? id,
    String? title,
    String? targetType,
    String? cycleType,
    String? referenceName,
    double? startValue,
    double? currentValue,
    double? targetValue,
    String? unit,
    DateTime? startDate,
    DateTime? endDate,
    bool? isCompleted,
  }) {
    return GoalTarget(
      id: id ?? this.id,
      title: title ?? this.title,
      targetType: targetType ?? this.targetType,
      cycleType: cycleType ?? this.cycleType,
      referenceName: referenceName ?? this.referenceName,
      startValue: startValue ?? this.startValue,
      currentValue: currentValue ?? this.currentValue,
      targetValue: targetValue ?? this.targetValue,
      unit: unit ?? this.unit,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'target_type': targetType,
      'cycle_type': cycleType,
      'reference_name': referenceName,
      'start_value': startValue,
      'current_value': currentValue,
      'target_value': targetValue,
      'unit': unit,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'is_completed': isCompleted ? 1 : 0,
    };
  }

  factory GoalTarget.fromMap(Map<String, dynamic> map) {
    return GoalTarget(
      id: map['id'] as int?,
      title: map['title'] as String,
      targetType: map['target_type'] as String,
      cycleType: map['cycle_type'] as String,
      referenceName: map['reference_name'] as String?,
      startValue: (map['start_value'] as num).toDouble(),
      currentValue: (map['current_value'] as num).toDouble(),
      targetValue: (map['target_value'] as num).toDouble(),
      unit: map['unit'] as String,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: DateTime.parse(map['end_date'] as String),
      isCompleted: (map['is_completed'] as int?) == 1,
    );
  }
}