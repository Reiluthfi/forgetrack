class WorkoutSession {
  final int? id;
  final int? templateId;
  final String name;
  final DateTime startedAt;
  final DateTime? completedAt;
  final int durationSeconds;
  final double totalVolumeKg;
  final bool isActive;
  final String? notes;
  final List<SessionExercise> exercises;

  const WorkoutSession({
    this.id,
    this.templateId,
    required this.name,
    required this.startedAt,
    this.completedAt,
    this.durationSeconds = 0,
    this.totalVolumeKg = 0.0,
    this.isActive = true,
    this.notes,
    this.exercises = const [],
  });

  WorkoutSession copyWith({
    int? id,
    int? templateId,
    String? name,
    DateTime? startedAt,
    DateTime? completedAt,
    int? durationSeconds,
    double? totalVolumeKg,
    bool? isActive,
    String? notes,
    List<SessionExercise>? exercises,
  }) {
    return WorkoutSession(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      name: name ?? this.name,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      totalVolumeKg: totalVolumeKg ?? this.totalVolumeKg,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
      exercises: exercises ?? this.exercises,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'template_id': templateId,
      'name': name,
      'started_at': startedAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'duration_seconds': durationSeconds,
      'total_volume_kg': totalVolumeKg,
      'is_active': isActive ? 1 : 0,
      'notes': notes,
    };
  }

  factory WorkoutSession.fromMap(
    Map<String, dynamic> map, {
    List<SessionExercise> exercises = const [],
  }) {
    return WorkoutSession(
      id: map['id'] as int?,
      templateId: map['template_id'] as int?,
      name: map['name'] as String,
      startedAt: DateTime.parse(map['started_at'] as String),
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
      durationSeconds: (map['duration_seconds'] as int?) ?? 0,
      totalVolumeKg: (map['total_volume_kg'] as num?)?.toDouble() ?? 0.0,
      isActive: (map['is_active'] as int?) == 1,
      notes: map['notes'] as String?,
      exercises: exercises,
    );
  }
}

class SessionExercise {
  final int? id;
  final int sessionId;
  final String exerciseName;
  final String muscleGroup;
  final int? equipmentId;
  final int restSeconds;
  final bool isUnilateral;
  final String? supersetGroup;
  final String? pinnedNote;
  final int sortOrder;
  final List<WorkoutSet> sets;

  const SessionExercise({
    this.id,
    required this.sessionId,
    required this.exerciseName,
    required this.muscleGroup,
    this.equipmentId,
    this.restSeconds = 90,
    this.isUnilateral = false,
    this.supersetGroup,
    this.pinnedNote,
    this.sortOrder = 0,
    this.sets = const [],
  });

  SessionExercise copyWith({
    int? id,
    int? sessionId,
    String? exerciseName,
    String? muscleGroup,
    int? equipmentId,
    int? restSeconds,
    bool? isUnilateral,
    String? supersetGroup,
    String? pinnedNote,
    int? sortOrder,
    List<WorkoutSet>? sets,
  }) {
    return SessionExercise(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      exerciseName: exerciseName ?? this.exerciseName,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      equipmentId: equipmentId ?? this.equipmentId,
      restSeconds: restSeconds ?? this.restSeconds,
      isUnilateral: isUnilateral ?? this.isUnilateral,
      supersetGroup: supersetGroup ?? this.supersetGroup,
      pinnedNote: pinnedNote ?? this.pinnedNote,
      sortOrder: sortOrder ?? this.sortOrder,
      sets: sets ?? this.sets,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'session_id': sessionId,
      'exercise_name': exerciseName,
      'muscle_group': muscleGroup,
      'equipment_id': equipmentId,
      'rest_seconds': restSeconds,
      'is_unilateral': isUnilateral ? 1 : 0,
      'superset_group': supersetGroup,
      'pinned_note': pinnedNote,
      'sort_order': sortOrder,
    };
  }

  factory SessionExercise.fromMap(
    Map<String, dynamic> map, {
    List<WorkoutSet> sets = const [],
  }) {
    return SessionExercise(
      id: map['id'] as int?,
      sessionId: map['session_id'] as int,
      exerciseName: map['exercise_name'] as String,
      muscleGroup: map['muscle_group'] as String,
      equipmentId: map['equipment_id'] as int?,
      restSeconds: (map['rest_seconds'] as int?) ?? 90,
      isUnilateral: (map['is_unilateral'] as int?) == 1,
      supersetGroup: map['superset_group'] as String?,
      pinnedNote: map['pinned_note'] as String?,
      sortOrder: (map['sort_order'] as int?) ?? 0,
      sets: sets,
    );
  }
}

class WorkoutSet {
  final int? id;
  final int sessionExerciseId;
  final int setNumber;
  final double weightKg; // True Total Weight (termasuk tare weight alat)
  final int reps;
  final double? rpe;
  final String setType; // 'Working', 'Warm-up', 'Drop Set'
  final bool isCompleted;
  final double estimated1Rm;
  final bool isPr;

  const WorkoutSet({
    this.id,
    required this.sessionExerciseId,
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    this.rpe,
    this.setType = 'Working',
    this.isCompleted = false,
    this.estimated1Rm = 0.0,
    this.isPr = false,
  });

  /// Formula Epley 1RM: Weight * (1 + Reps / 30)
  static double calculate1RM(double weight, int reps) {
    if (weight <= 0 || reps <= 0) return 0.0;
    if (reps == 1) return weight;
    return weight * (1.0 + (reps / 30.0));
  }

  WorkoutSet copyWith({
    int? id,
    int? sessionExerciseId,
    int? setNumber,
    double? weightKg,
    int? reps,
    double? rpe,
    String? setType,
    bool? isCompleted,
    double? estimated1Rm,
    bool? isPr,
  }) {
    return WorkoutSet(
      id: id ?? this.id,
      sessionExerciseId: sessionExerciseId ?? this.sessionExerciseId,
      setNumber: setNumber ?? this.setNumber,
      weightKg: weightKg ?? this.weightKg,
      reps: reps ?? this.reps,
      rpe: rpe ?? this.rpe,
      setType: setType ?? this.setType,
      isCompleted: isCompleted ?? this.isCompleted,
      estimated1Rm: estimated1Rm ?? this.estimated1Rm,
      isPr: isPr ?? this.isPr,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'session_exercise_id': sessionExerciseId,
      'set_number': setNumber,
      'weight_kg': weightKg,
      'reps': reps,
      'rpe': rpe,
      'set_type': setType,
      'is_completed': isCompleted ? 1 : 0,
      'estimated_1rm': estimated1Rm,
      'is_pr': isPr ? 1 : 0,
    };
  }

  factory WorkoutSet.fromMap(Map<String, dynamic> map) {
    return WorkoutSet(
      id: map['id'] as int?,
      sessionExerciseId: map['session_exercise_id'] as int,
      setNumber: map['set_number'] as int,
      weightKg: (map['weight_kg'] as num).toDouble(),
      reps: map['reps'] as int,
      rpe: (map['rpe'] as num?)?.toDouble(),
      setType: (map['set_type'] as String?) ?? 'Working',
      isCompleted: (map['is_completed'] as int?) == 1,
      estimated1Rm: (map['estimated_1rm'] as num?)?.toDouble() ?? 0.0,
      isPr: (map['is_pr'] as int?) == 1,
    );
  }
}