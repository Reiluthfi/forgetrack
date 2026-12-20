import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CatalogExercise {
  final String name;
  final String muscleGroup;
  final bool isCustom;

  const CatalogExercise({
    required this.name,
    required this.muscleGroup,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'muscleGroup': muscleGroup,
      };

  factory CatalogExercise.fromJson(Map<String, dynamic> json) {
    return CatalogExercise(
      name: json['name'] as String,
      muscleGroup: json['muscleGroup'] as String,
      isCustom: true,
    );
  }
}

class ExerciseCatalog {
  static const String _customKey = 'custom_exercise_catalog_v1';

  static const List<String> muscleGroups = [
    'All',
    'Chest',
    'Back',
    'Legs',
    'Shoulders',
    'Arms',
    'Core',
  ];

  static const List<CatalogExercise> builtIn = [
    // Chest
    CatalogExercise(name: 'Barbell Bench Press', muscleGroup: 'Chest'),
    CatalogExercise(name: 'Incline Barbell Bench Press', muscleGroup: 'Chest'),
    CatalogExercise(name: 'Dumbbell Bench Press', muscleGroup: 'Chest'),
    CatalogExercise(name: 'Incline Dumbbell Press', muscleGroup: 'Chest'),
    CatalogExercise(name: 'Dumbbell Flyes', muscleGroup: 'Chest'),
    CatalogExercise(name: 'Cable Chest Fly', muscleGroup: 'Chest'),
    CatalogExercise(name: 'Machine Chest Press', muscleGroup: 'Chest'),
    CatalogExercise(name: 'Pec Deck Machine', muscleGroup: 'Chest'),
    CatalogExercise(name: 'Chest Dips', muscleGroup: 'Chest'),
    CatalogExercise(name: 'Push-Up', muscleGroup: 'Chest'),

    // Back
    CatalogExercise(name: 'Deadlift', muscleGroup: 'Back'),
    CatalogExercise(name: 'Barbell Bent-Over Row', muscleGroup: 'Back'),
    CatalogExercise(name: 'Single-Arm Dumbbell Row', muscleGroup: 'Back'),
    CatalogExercise(name: 'Lat Pulldown', muscleGroup: 'Back'),
    CatalogExercise(name: 'Seated Cable Row', muscleGroup: 'Back'),
    CatalogExercise(name: 'T-Bar Row', muscleGroup: 'Back'),
    CatalogExercise(name: 'Pull-Up', muscleGroup: 'Back'),
    CatalogExercise(name: 'Chin-Up', muscleGroup: 'Back'),
    CatalogExercise(name: 'Face Pull', muscleGroup: 'Back'),
    CatalogExercise(name: 'Straight-Arm Pulldown', muscleGroup: 'Back'),

    // Legs
    CatalogExercise(name: 'Barbell Back Squat', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Front Squat', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Leg Press', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Hack Squat', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Romanian Deadlift (RDL)', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Leg Extension', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Seated Leg Curl', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Lying Leg Curl', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Bulgarian Split Squat', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Walking Lunges', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Hip Thrust', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Standing Calf Raise', muscleGroup: 'Legs'),
    CatalogExercise(name: 'Seated Calf Raise', muscleGroup: 'Legs'),

    // Shoulders
    CatalogExercise(name: 'Overhead Press (Barbell)', muscleGroup: 'Shoulders'),
    CatalogExercise(name: 'Dumbbell Shoulder Press', muscleGroup: 'Shoulders'),
    CatalogExercise(name: 'Arnold Press', muscleGroup: 'Shoulders'),
    CatalogExercise(name: 'Dumbbell Lateral Raise', muscleGroup: 'Shoulders'),
    CatalogExercise(name: 'Cable Lateral Raise', muscleGroup: 'Shoulders'),
    CatalogExercise(name: 'Front Raise', muscleGroup: 'Shoulders'),
    CatalogExercise(name: 'Rear Delt Fly', muscleGroup: 'Shoulders'),
    CatalogExercise(name: 'Dumbbell Shrugs', muscleGroup: 'Shoulders'),

    // Arms
    CatalogExercise(name: 'Barbell Bicep Curl', muscleGroup: 'Arms'),
    CatalogExercise(name: 'Dumbbell Bicep Curl', muscleGroup: 'Arms'),
    CatalogExercise(name: 'Hammer Curl', muscleGroup: 'Arms'),
    CatalogExercise(name: 'Incline Dumbbell Curl', muscleGroup: 'Arms'),
    CatalogExercise(name: 'Preacher Curl', muscleGroup: 'Arms'),
    CatalogExercise(name: 'Cable Tricep Pushdown', muscleGroup: 'Arms'),
    CatalogExercise(name: 'Overhead Tricep Extension', muscleGroup: 'Arms'),
    CatalogExercise(name: 'Skull Crusher', muscleGroup: 'Arms'),
    CatalogExercise(name: 'Tricep Dips', muscleGroup: 'Arms'),

    // Core
    CatalogExercise(name: 'Plank', muscleGroup: 'Core'),
    CatalogExercise(name: 'Hanging Leg Raise', muscleGroup: 'Core'),
    CatalogExercise(name: 'Cable Crunch', muscleGroup: 'Core'),
    CatalogExercise(name: 'Ab Wheel Rollout', muscleGroup: 'Core'),
    CatalogExercise(name: 'Russian Twist', muscleGroup: 'Core'),
  ];

  static Future<List<CatalogExercise>> loadAll() async {
    final customs = await loadCustom();
    return [...customs, ...builtIn];
  }

  static Future<List<CatalogExercise>> loadCustom() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => CatalogExercise.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> addCustom(String name, String muscleGroup) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final current = await loadCustom();
    final exists = current.any(
      (e) => e.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) return;
    current.insert(
      0,
      CatalogExercise(name: trimmed, muscleGroup: muscleGroup, isCustom: true),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _customKey,
      jsonEncode(current.map((e) => e.toJson()).toList()),
    );
  }
}