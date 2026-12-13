class WorkoutTemplate {
  final int? id;
  final String name;
  final String? description;
  final int sortOrder;
  final List<TemplateExercise> exercises;

  const WorkoutTemplate({
    this.id,
    required this.name,
    this.description,
    this.sortOrder = 0,
    this.exercises = const [],
  });

  WorkoutTemplate copyWith({
    int? id,
    String? name,
    String? description,
    int? sortOrder,
    List<TemplateExercise>? exercises,
  }) {
    return WorkoutTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      sortOrder: sortOrder ?? this.sortOrder,
      exercises: exercises ?? this.exercises,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'description': description,
      'sort_order': sortOrder,
    };
  }

  factory WorkoutTemplate.fromMap(
    Map<String, dynamic> map, {
    List<TemplateExercise> exercises = const [],
  }) {
    return WorkoutTemplate(
      id: map['id'] as int?,
      name: map['name'] as String,
      description: map['description'] as String?,
      sortOrder: (map['sort_order'] as int?) ?? 0,
      exercises: exercises,
    );
  }
}

class TemplateExercise {
  final int? id;
  final int templateId;
  final String exerciseName;
  final String muscleGroup; // Chest, Back, Legs, Shoulders, Arms, Core
  final int? defaultEquipmentId;
  final int targetSets;
  final String targetRepRange; // e.g. '8-12'
  final int restSeconds;
  final bool isUnilateral;
  final String? supersetGroup; // e.g. 'SS1', 'SS2', null
  final String? pinnedNote;
  final int sortOrder;

  const TemplateExercise({
    this.id,
    required this.templateId,
    required this.exerciseName,
    required this.muscleGroup,
    this.defaultEquipmentId,
    this.targetSets = 3,
    this.targetRepRange = '8-12',
    this.restSeconds = 90,
    this.isUnilateral = false,
    this.supersetGroup,
    this.pinnedNote,
    this.sortOrder = 0,
  });

  TemplateExercise copyWith({
    int? id,
    int? templateId,
    String? exerciseName,
    String? muscleGroup,
    int? defaultEquipmentId,
    int? targetSets,
    String? targetRepRange,
    int? restSeconds,
    bool? isUnilateral,
    String? supersetGroup,
    String? pinnedNote,
    int? sortOrder,
  }) {
    return TemplateExercise(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      exerciseName: exerciseName ?? this.exerciseName,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      defaultEquipmentId: defaultEquipmentId ?? this.defaultEquipmentId,
      targetSets: targetSets ?? this.targetSets,
      targetRepRange: targetRepRange ?? this.targetRepRange,
      restSeconds: restSeconds ?? this.restSeconds,
      isUnilateral: isUnilateral ?? this.isUnilateral,
      supersetGroup: supersetGroup ?? this.supersetGroup,
      pinnedNote: pinnedNote ?? this.pinnedNote,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'template_id': templateId,
      'exercise_name': exerciseName,
      'muscle_group': muscleGroup,
      'default_equipment_id': defaultEquipmentId,
      'target_sets': targetSets,
      'target_rep_range': targetRepRange,
      'rest_seconds': restSeconds,
      'is_unilateral': isUnilateral ? 1 : 0,
      'superset_group': supersetGroup,
      'pinned_note': pinnedNote,
      'sort_order': sortOrder,
    };
  }

  factory TemplateExercise.fromMap(Map<String, dynamic> map) {
    return TemplateExercise(
      id: map['id'] as int?,
      templateId: map['template_id'] as int,
      exerciseName: map['exercise_name'] as String,
      muscleGroup: map['muscle_group'] as String,
      defaultEquipmentId: map['default_equipment_id'] as int?,
      targetSets: (map['target_sets'] as int?) ?? 3,
      targetRepRange: (map['target_rep_range'] as String?) ?? '8-12',
      restSeconds: (map['rest_seconds'] as int?) ?? 90,
      isUnilateral: (map['is_unilateral'] as int?) == 1,
      supersetGroup: map['superset_group'] as String?,
      pinnedNote: map['pinned_note'] as String?,
      sortOrder: (map['sort_order'] as int?) ?? 0,
    );
  }
}