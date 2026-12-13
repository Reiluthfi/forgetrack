import 'dart:async';
import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/body_metric_model.dart';
import '../models/equipment_model.dart';
import '../models/goal_target_model.dart';
import '../models/workout_session_model.dart';
import '../models/workout_template_model.dart';

class ExerciseBests {
  final double maxWeight;
  final double max1Rm;
  final double maxVolume;

  const ExerciseBests({
    required this.maxWeight,
    required this.max1Rm,
    required this.maxVolume,
  });
}

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'gym_tracker_offline.db');

    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE equipment (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        tare_weight_kg REAL NOT NULL DEFAULT 0.0,
        category TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE weight_plates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        weight_kg REAL NOT NULL UNIQUE,
        count_available INTEGER NOT NULL DEFAULT 4
      )
    ''');

    await db.execute('''
      CREATE TABLE workout_templates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE template_exercises (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        template_id INTEGER NOT NULL,
        exercise_name TEXT NOT NULL,
        muscle_group TEXT NOT NULL,
        default_equipment_id INTEGER,
        target_sets INTEGER NOT NULL DEFAULT 3,
        target_rep_range TEXT NOT NULL DEFAULT '8-12',
        rest_seconds INTEGER NOT NULL DEFAULT 90,
        is_unilateral INTEGER NOT NULL DEFAULT 0,
        superset_group TEXT,
        pinned_note TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (template_id) REFERENCES workout_templates (id) ON DELETE CASCADE,
        FOREIGN KEY (default_equipment_id) REFERENCES equipment (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE workout_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        template_id INTEGER,
        name TEXT NOT NULL,
        started_at TEXT NOT NULL,
        completed_at TEXT,
        duration_seconds INTEGER NOT NULL DEFAULT 0,
        total_volume_kg REAL NOT NULL DEFAULT 0.0,
        is_active INTEGER NOT NULL DEFAULT 1,
        notes TEXT,
        FOREIGN KEY (template_id) REFERENCES workout_templates (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE session_exercises (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id INTEGER NOT NULL,
        exercise_name TEXT NOT NULL,
        muscle_group TEXT NOT NULL,
        equipment_id INTEGER,
        rest_seconds INTEGER NOT NULL DEFAULT 90,
        is_unilateral INTEGER NOT NULL DEFAULT 0,
        superset_group TEXT,
        pinned_note TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (session_id) REFERENCES workout_sessions (id) ON DELETE CASCADE,
        FOREIGN KEY (equipment_id) REFERENCES equipment (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE workout_sets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_exercise_id INTEGER NOT NULL,
        set_number INTEGER NOT NULL,
        weight_kg REAL NOT NULL DEFAULT 0.0,
        reps INTEGER NOT NULL DEFAULT 0,
        rpe REAL,
        set_type TEXT NOT NULL DEFAULT 'Working',
        is_completed INTEGER NOT NULL DEFAULT 0,
        estimated_1rm REAL NOT NULL DEFAULT 0.0,
        is_pr INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (session_exercise_id) REFERENCES session_exercises (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE exercise_notes (
        exercise_name TEXT PRIMARY KEY,
        pinned_note TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE goal_targets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        target_type TEXT NOT NULL,
        cycle_type TEXT NOT NULL,
        reference_name TEXT,
        start_value REAL NOT NULL,
        current_value REAL NOT NULL,
        target_value REAL NOT NULL,
        unit TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE body_metrics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        recorded_at TEXT NOT NULL,
        weight_kg REAL,
        waist_navel_cm REAL,
        arm_cm REAL,
        left_arm_cm REAL,
        right_arm_cm REAL,
        note TEXT
      )
    ''');

    await _seedInitialData(db);
  }

  Future<void> _seedInitialData(Database db) async {
    final now = DateTime.now();

    final barbellId = await db.insert('equipment', {
      'name': 'Olympic Barbell',
      'tare_weight_kg': 20.0,
      'category': 'Barbell',
    });
    await db.insert('equipment', {
      'name': 'Smith Machine',
      'tare_weight_kg': 15.0,
      'category': 'Machine',
    });
    await db.insert('equipment', {
      'name': 'Leg Press Sled',
      'tare_weight_kg': 35.0,
      'category': 'Machine',
    });
    final ezBarId = await db.insert('equipment', {
      'name': 'EZ Curl Bar',
      'tare_weight_kg': 8.0,
      'category': 'Barbell',
    });
    final dumbbellId = await db.insert('equipment', {
      'name': 'Dumbbell / Weight Stack',
      'tare_weight_kg': 0.0,
      'category': 'Free Weight',
    });

    final plates = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25];
    for (final w in plates) {
      await db.insert('weight_plates', {
        'weight_kg': w,
        'count_available': w >= 10 ? 6 : 4,
      });
    }

    final pushTemplateId = await db.insert('workout_templates', {
      'name': 'Push Day (Chest, Shoulders, Triceps)',
      'description': 'Fokus compound dada atas/tengah & superset bahu-tricep.',
      'sort_order': 0,
    });

    await db.insert('template_exercises', {
      'template_id': pushTemplateId,
      'exercise_name': 'Barbell Bench Press',
      'muscle_group': 'Chest',
      'default_equipment_id': barbellId,
      'target_sets': 4,
      'target_rep_range': '6-10',
      'rest_seconds': 120,
      'is_unilateral': 0,
      'superset_group': null,
      'pinned_note': 'J-hook lubang #10, safety bar lubang #6.',
      'sort_order': 0,
    });

    await db.insert('template_exercises', {
      'template_id': pushTemplateId,
      'exercise_name': 'Incline Dumbbell Press',
      'muscle_group': 'Chest',
      'default_equipment_id': dumbbellId,
      'target_sets': 3,
      'target_rep_range': '8-12',
      'rest_seconds': 90,
      'is_unilateral': 0,
      'superset_group': null,
      'pinned_note': 'Bench sudut 30 derajat (notch #3).',
      'sort_order': 1,
    });

    await db.insert('template_exercises', {
      'template_id': pushTemplateId,
      'exercise_name': 'Dumbbell Lateral Raise',
      'muscle_group': 'Shoulders',
      'default_equipment_id': dumbbellId,
      'target_sets': 3,
      'target_rep_range': '12-15',
      'rest_seconds': 0,
      'is_unilateral': 0,
      'superset_group': 'SS1',
      'pinned_note': 'Tahan 1 detik di puncak gerakan.',
      'sort_order': 2,
    });

    await db.insert('template_exercises', {
      'template_id': pushTemplateId,
      'exercise_name': 'Cable Tricep Pushdown',
      'muscle_group': 'Arms',
      'default_equipment_id': dumbbellId,
      'target_sets': 3,
      'target_rep_range': '12-15',
      'rest_seconds': 75,
      'is_unilateral': 0,
      'superset_group': 'SS1',
      'pinned_note': 'Pulley posisi paling atas, pakai rope attachment.',
      'sort_order': 3,
    });

    final pullTemplateId = await db.insert('workout_templates', {
      'name': 'Pull Day (Back, Rear Delt, Biceps)',
      'description': 'Latihan punggung lebar & tebal dengan unilateral row.',
      'sort_order': 1,
    });

    await db.insert('template_exercises', {
      'template_id': pullTemplateId,
      'exercise_name': 'Lat Pulldown',
      'muscle_group': 'Back',
      'default_equipment_id': dumbbellId,
      'target_sets': 4,
      'target_rep_range': '8-12',
      'rest_seconds': 90,
      'is_unilateral': 0,
      'superset_group': null,
      'pinned_note': 'Bantalan paha lubang #3, grip selebar bahu.',
      'sort_order': 0,
    });

    await db.insert('template_exercises', {
      'template_id': pullTemplateId,
      'exercise_name': 'Single-Arm Dumbbell Row',
      'muscle_group': 'Back',
      'default_equipment_id': dumbbellId,
      'target_sets': 3,
      'target_rep_range': '10-12',
      'rest_seconds': 75,
      'is_unilateral': 1,
      'superset_group': null,
      'pinned_note': 'Tarik ke arah pinggul (hip pocket).',
      'sort_order': 1,
    });

    await db.insert('template_exercises', {
      'template_id': pullTemplateId,
      'exercise_name': 'EZ Bar Bicep Curl',
      'muscle_group': 'Arms',
      'default_equipment_id': ezBarId,
      'target_sets': 3,
      'target_rep_range': '10-12',
      'rest_seconds': 60,
      'is_unilateral': 0,
      'superset_group': null,
      'pinned_note': 'Grip dalam, siku terkunci di samping badan.',
      'sort_order': 2,
    });

    await db.insert('exercise_notes', {
      'exercise_name': 'Barbell Bench Press',
      'pinned_note': 'J-hook lubang #10, safety bar lubang #6.',
    });
    await db.insert('exercise_notes', {
      'exercise_name': 'Lat Pulldown',
      'pinned_note': 'Bantalan paha lubang #3, grip selebar bahu.',
    });

    final pastStart = now.subtract(const Duration(days: 3, hours: 1));
    final pastEnd = now.subtract(const Duration(days: 3));
    final pastSessionId = await db.insert('workout_sessions', {
      'template_id': pushTemplateId,
      'name': 'Push Day (Chest, Shoulders, Triceps)',
      'started_at': pastStart.toIso8601String(),
      'completed_at': pastEnd.toIso8601String(),
      'duration_seconds': 3600,
      'total_volume_kg': 2940.0,
      'is_active': 0,
      'notes': 'Sesi awal berjalan lancar, bahu terasa solid.',
    });

    final se1 = await db.insert('session_exercises', {
      'session_id': pastSessionId,
      'exercise_name': 'Barbell Bench Press',
      'muscle_group': 'Chest',
      'equipment_id': barbellId,
      'rest_seconds': 120,
      'is_unilateral': 0,
      'pinned_note': 'J-hook lubang #10, safety bar lubang #6.',
      'sort_order': 0,
    });

    final benchSets = [
      {'set': 1, 'w': 60.0, 'r': 10, 'rpe': 7.5},
      {'set': 2, 'w': 65.0, 'r': 8, 'rpe': 8.5},
      {'set': 3, 'w': 65.0, 'r': 8, 'rpe': 9.0},
    ];
    for (final s in benchSets) {
      final w = s['w'] as double;
      final r = s['r'] as int;
      await db.insert('workout_sets', {
        'session_exercise_id': se1,
        'set_number': s['set'],
        'weight_kg': w,
        'reps': r,
        'rpe': s['rpe'],
        'set_type': 'Working',
        'is_completed': 1,
        'estimated_1rm': WorkoutSet.calculate1RM(w, r),
        'is_pr': s['set'] == 2 ? 1 : 0,
      });
    }

    final se2 = await db.insert('session_exercises', {
      'session_id': pastSessionId,
      'exercise_name': 'Incline Dumbbell Press',
      'muscle_group': 'Chest',
      'equipment_id': dumbbellId,
      'rest_seconds': 90,
      'is_unilateral': 0,
      'pinned_note': 'Bench sudut 30 derajat (notch #3).',
      'sort_order': 1,
    });

    for (int i = 1; i <= 3; i++) {
      await db.insert('workout_sets', {
        'session_exercise_id': se2,
        'set_number': i,
        'weight_kg': 40.0,
        'reps': 10,
        'rpe': 8.0,
        'set_type': 'Working',
        'is_completed': 1,
        'estimated_1rm': WorkoutSet.calculate1RM(40.0, 10),
        'is_pr': i == 1 ? 1 : 0,
      });
    }

    await db.insert('goal_targets', {
      'title': '8 Sesi Latihan dalam 2 Minggu',
      'target_type': 'frequency',
      'cycle_type': 'biweekly',
      'reference_name': null,
      'start_value': 0.0,
      'current_value': 1.0,
      'target_value': 8.0,
      'unit': 'sesi',
      'start_date': now.subtract(const Duration(days: 4)).toIso8601String(),
      'end_date': now.add(const Duration(days: 10)).toIso8601String(),
      'is_completed': 0,
    });

    await db.insert('goal_targets', {
      'title': 'Target Bench Press 80 kg',
      'target_type': 'strength',
      'cycle_type': 'monthly',
      'reference_name': 'Barbell Bench Press',
      'start_value': 65.0,
      'current_value': 65.0,
      'target_value': 80.0,
      'unit': 'kg',
      'start_date': DateTime(now.year, now.month, 1).toIso8601String(),
      'end_date': DateTime(now.year, now.month + 1, 0).toIso8601String(),
      'is_completed': 0,
    });

    await db.insert('body_metrics', {
      'recorded_at': now.subtract(const Duration(days: 14)).toIso8601String(),
      'weight_kg': 74.5,
      'waist_navel_cm': 83.0,
      'arm_cm': 35.5,
      'left_arm_cm': 35.3,
      'right_arm_cm': 35.6,
      'note': 'Baseline check-in awal bulan.',
    });

    await db.insert('body_metrics', {
      'recorded_at': now.subtract(const Duration(days: 2)).toIso8601String(),
      'weight_kg': 73.8,
      'waist_navel_cm': 81.5,
      'arm_cm': 36.0,
      'left_arm_cm': 35.8,
      'right_arm_cm': 36.1,
      'note': 'Pinggang mengecil, lingkar lengan naik.',
    });
  }

  Future<List<Equipment>> getAllEquipment() async {
    final db = await database;
    final maps = await db.query('equipment', orderBy: 'id ASC');
    return maps.map((m) => Equipment.fromMap(m)).toList();
  }

  Future<int> insertEquipment(Equipment item) async {
    final db = await database;
    return db.insert('equipment', item.toMap());
  }

  Future<int> updateEquipment(Equipment item) async {
    final db = await database;
    return db.update(
      'equipment',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteEquipment(int id) async {
    final db = await database;
    return db.delete('equipment', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<WeightPlate>> getAllPlates() async {
    final db = await database;
    final maps = await db.query('weight_plates', orderBy: 'weight_kg DESC');
    return maps.map((m) => WeightPlate.fromMap(m)).toList();
  }

  Future<void> upsertPlate(WeightPlate plate) async {
    final db = await database;
    await db.insert(
      'weight_plates',
      plate.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> deletePlate(int id) async {
    final db = await database;
    return db.delete('weight_plates', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<WorkoutTemplate>> getAllTemplates() async {
    final db = await database;
    final templateMaps =
        await db.query('workout_templates', orderBy: 'sort_order ASC, id ASC');
    final List<WorkoutTemplate> results = [];

    for (final tMap in templateMaps) {
      final tId = tMap['id'] as int;
      final exMaps = await db.query(
        'template_exercises',
        where: 'template_id = ?',
        whereArgs: [tId],
        orderBy: 'sort_order ASC, id ASC',
      );
      final exercises = exMaps.map((e) => TemplateExercise.fromMap(e)).toList();
      results.add(WorkoutTemplate.fromMap(tMap, exercises: exercises));
    }
    return results;
  }

  Future<int> saveTemplate(WorkoutTemplate template) async {
    final db = await database;
    return db.transaction((txn) async {
      int templateId;
      if (template.id == null) {
        templateId = await txn.insert('workout_templates', template.toMap());
      } else {
        templateId = template.id!;
        await txn.update(
          'workout_templates',
          template.toMap(),
          where: 'id = ?',
          whereArgs: [templateId],
        );
        await txn.delete(
          'template_exercises',
          where: 'template_id = ?',
          whereArgs: [templateId],
        );
      }

      for (int i = 0; i < template.exercises.length; i++) {
        final ex = template.exercises[i].copyWith(
          templateId: templateId,
          sortOrder: i,
        );
        final map = ex.toMap()..remove('id');
        await txn.insert('template_exercises', map);
      }
      return templateId;
    });
  }

  Future<int> deleteTemplate(int id) async {
    final db = await database;
    return db.delete('workout_templates', where: 'id = ?', whereArgs: [id]);
  }

  Future<String?> getPinnedNote(String exerciseName) async {
    final db = await database;
    final res = await db.query(
      'exercise_notes',
      where: 'LOWER(exercise_name) = ?',
      whereArgs: [exerciseName.trim().toLowerCase()],
      limit: 1,
    );
    if (res.isEmpty) return null;
    return res.first['pinned_note'] as String?;
  }

  Future<void> savePinnedNote(String exerciseName, String note) async {
    final db = await database;
    await db.insert(
      'exercise_notes',
      {
        'exercise_name': exerciseName.trim(),
        'pinned_note': note.trim(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<WorkoutSession?> getActiveSession() async {
    final db = await database;
    final maps = await db.query(
      'workout_sessions',
      where: 'is_active = 1',
      orderBy: 'id DESC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return _hydrateSession(db, maps.first);
  }

  Future<List<WorkoutSession>> getCompletedSessions() async {
    final db = await database;
    final maps = await db.query(
      'workout_sessions',
      where: 'is_active = 0',
      orderBy: 'completed_at DESC',
    );
    final List<WorkoutSession> sessions = [];
    for (final m in maps) {
      sessions.add(await _hydrateSession(db, m));
    }
    return sessions;
  }

  Future<WorkoutSession> _hydrateSession(
    DatabaseExecutor db,
    Map<String, dynamic> sessionMap,
  ) async {
    final sId = sessionMap['id'] as int;
    final exMaps = await db.query(
      'session_exercises',
      where: 'session_id = ?',
      whereArgs: [sId],
      orderBy: 'sort_order ASC, id ASC',
    );

    final List<SessionExercise> exercises = [];
    for (final eMap in exMaps) {
      final seId = eMap['id'] as int;
      final setMaps = await db.query(
        'workout_sets',
        where: 'session_exercise_id = ?',
        whereArgs: [seId],
        orderBy: 'set_number ASC, id ASC',
      );
      final sets = setMaps.map((s) => WorkoutSet.fromMap(s)).toList();
      exercises.add(SessionExercise.fromMap(eMap, sets: sets));
    }
    return WorkoutSession.fromMap(sessionMap, exercises: exercises);
  }

  Future<WorkoutSession> persistSession(WorkoutSession session) async {
    final db = await database;
    return db.transaction((txn) async {
      int sessionId;
      if (session.id == null) {
        sessionId = await txn.insert('workout_sessions', session.toMap());
      } else {
        sessionId = session.id!;
        await txn.update(
          'workout_sessions',
          session.toMap(),
          where: 'id = ?',
          whereArgs: [sessionId],
        );
        await txn.delete(
          'session_exercises',
          where: 'session_id = ?',
          whereArgs: [sessionId],
        );
      }

      for (int i = 0; i < session.exercises.length; i++) {
        final ex = session.exercises[i].copyWith(
          sessionId: sessionId,
          sortOrder: i,
        );
        final exMap = ex.toMap()..remove('id');
        final seId = await txn.insert('session_exercises', exMap);

        for (int j = 0; j < ex.sets.length; j++) {
          final st = ex.sets[j].copyWith(
            sessionExerciseId: seId,
            setNumber: j + 1,
          );
          final stMap = st.toMap()..remove('id');
          await txn.insert('workout_sets', stMap);
        }
      }

      final updatedMaps = await txn.query(
        'workout_sessions',
        where: 'id = ?',
        whereArgs: [sessionId],
      );
      return _hydrateSession(txn, updatedMaps.first);
    });
  }

  Future<void> deleteSession(int id) async {
    final db = await database;
    await db.delete('workout_sessions', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<WorkoutSet>> getLastWorkoutSets(String exerciseName) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT se.id AS se_id
      FROM session_exercises se
      INNER JOIN workout_sessions ws ON se.session_id = ws.id
      WHERE ws.is_active = 0 AND LOWER(se.exercise_name) = ?
      ORDER BY ws.completed_at DESC
      LIMIT 1
    ''', [exerciseName.trim().toLowerCase()]);

    if (rows.isEmpty) return [];
    final seId = rows.first['se_id'] as int;
    final setMaps = await db.query(
      'workout_sets',
      where: 'session_exercise_id = ? AND is_completed = 1',
      whereArgs: [seId],
      orderBy: 'set_number ASC',
    );
    return setMaps.map((m) => WorkoutSet.fromMap(m)).toList();
  }

  Future<ExerciseBests> getExerciseHistoricalBests(String exerciseName) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT 
        COALESCE(MAX(st.weight_kg), 0) AS max_weight,
        COALESCE(MAX(st.estimated_1rm), 0) AS max_1rm,
        COALESCE(MAX(st.weight_kg * st.reps), 0) AS max_volume
      FROM workout_sets st
      INNER JOIN session_exercises se ON st.session_exercise_id = se.id
      INNER JOIN workout_sessions ws ON se.session_id = ws.id
      WHERE ws.is_active = 0 
        AND st.is_completed = 1
        AND LOWER(se.exercise_name) = ?
    ''', [exerciseName.trim().toLowerCase()]);

    final row = rows.first;
    return ExerciseBests(
      maxWeight: (row['max_weight'] as num).toDouble(),
      max1Rm: (row['max_1rm'] as num).toDouble(),
      maxVolume: (row['max_volume'] as num).toDouble(),
    );
  }

  Future<Map<String, int>> getWeeklyWorkingSetsByMuscle() async {
    final db = await database;
    final sevenDaysAgo =
        DateTime.now().subtract(const Duration(days: 7)).toIso8601String();

    final rows = await db.rawQuery('''
      SELECT se.muscle_group, COUNT(st.id) AS total_sets
      FROM workout_sets st
      INNER JOIN session_exercises se ON st.session_exercise_id = se.id
      INNER JOIN workout_sessions ws ON se.session_id = ws.id
      WHERE ws.is_active = 0
        AND st.is_completed = 1
        AND st.set_type = 'Working'
        AND ws.completed_at >= ?
      GROUP BY se.muscle_group
    ''', [sevenDaysAgo]);

    final Map<String, int> result = {
      'Chest': 0,
      'Back': 0,
      'Legs': 0,
      'Shoulders': 0,
      'Arms': 0,
      'Core': 0,
    };

    for (final row in rows) {
      final group = row['muscle_group'] as String;
      final count = (row['total_sets'] as num).toInt();
      result[group] = (result[group] ?? 0) + count;
    }
    return result;
  }

  Future<List<GoalTarget>> getAllTargets() async {
    final db = await database;
    final maps = await db.query('goal_targets', orderBy: 'end_date ASC');
    return maps.map((m) => GoalTarget.fromMap(m)).toList();
  }

  Future<int> insertTarget(GoalTarget target) async {
    final db = await database;
    return db.insert('goal_targets', target.toMap());
  }

  Future<int> updateTarget(GoalTarget target) async {
    final db = await database;
    return db.update(
      'goal_targets',
      target.toMap(),
      where: 'id = ?',
      whereArgs: [target.id],
    );
  }

  Future<int> deleteTarget(int id) async {
    final db = await database;
    return db.delete('goal_targets', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> syncTargetsAfterWorkout(WorkoutSession completedSession) async {
    final targets = await getAllTargets();
    for (final t in targets) {
      if (t.isCompleted) continue;

      if (t.targetType == 'frequency') {
        if (completedSession.startedAt.isAfter(t.startDate) &&
            completedSession.startedAt.isBefore(t.endDate)) {
          final nextVal = t.currentValue + 1;
          await updateTarget(t.copyWith(
            currentValue: nextVal,
            isCompleted: nextVal >= t.targetValue,
          ));
        }
      } else if (t.targetType == 'strength' && t.referenceName != null) {
        double sessionBest = t.currentValue;
        for (final ex in completedSession.exercises) {
          if (ex.exerciseName.toLowerCase() ==
              t.referenceName!.toLowerCase()) {
            for (final s in ex.sets) {
              if (s.isCompleted && s.weightKg > sessionBest) {
                sessionBest = s.weightKg;
              }
            }
          }
        }
        if (sessionBest > t.currentValue) {
          await updateTarget(t.copyWith(
            currentValue: sessionBest,
            isCompleted: sessionBest >= t.targetValue,
          ));
        }
      }
    }
  }

  Future<List<BodyMetric>> getAllBodyMetrics() async {
    final db = await database;
    final maps = await db.query('body_metrics', orderBy: 'recorded_at DESC');
    return maps.map((m) => BodyMetric.fromMap(m)).toList();
  }

  Future<int> insertBodyMetric(BodyMetric metric) async {
    final db = await database;
    final id = await db.insert('body_metrics', metric.toMap());

    final targets = await getAllTargets();
    for (final t in targets) {
      if (t.targetType != 'body_metric' || t.isCompleted) continue;
      double? latestVal;
      if (t.referenceName == 'weight' && metric.weightKg != null) {
        latestVal = metric.weightKg;
      } else if (t.referenceName == 'navel' && metric.waistNavelCm != null) {
        latestVal = metric.waistNavelCm;
      } else if (t.referenceName == 'arm' && metric.armCm != null) {
        latestVal = metric.armCm;
      }

      if (latestVal != null) {
        final reached = t.targetValue < t.startValue
            ? latestVal <= t.targetValue
            : latestVal >= t.targetValue;
        await updateTarget(t.copyWith(
          currentValue: latestVal,
          isCompleted: reached,
        ));
      }
    }
    return id;
  }

  Future<int> deleteBodyMetric(int id) async {
    final db = await database;
    return db.delete('body_metrics', where: 'id = ?', whereArgs: [id]);
  }

  Future<String> exportDatabaseToJson() async {
    final db = await database;
    final tables = [
      'equipment',
      'weight_plates',
      'workout_templates',
      'template_exercises',
      'workout_sessions',
      'session_exercises',
      'workout_sets',
      'exercise_notes',
      'goal_targets',
      'body_metrics',
    ];

    final Map<String, dynamic> dump = {
      'schema_version': 1,
      'exported_at': DateTime.now().toIso8601String(),
    };

    for (final table in tables) {
      dump[table] = await db.query(table);
    }
    return const JsonEncoder.withIndent('  ').convert(dump);
  }

  Future<void> importDatabaseFromJson(String jsonString) async {
    final Map<String, dynamic> dump =
        jsonDecode(jsonString) as Map<String, dynamic>;
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete('workout_sets');
      await txn.delete('session_exercises');
      await txn.delete('workout_sessions');
      await txn.delete('template_exercises');
      await txn.delete('workout_templates');
      await txn.delete('equipment');
      await txn.delete('weight_plates');
      await txn.delete('exercise_notes');
      await txn.delete('goal_targets');
      await txn.delete('body_metrics');

      final insertOrder = [
        'equipment',
        'weight_plates',
        'workout_templates',
        'template_exercises',
        'workout_sessions',
        'session_exercises',
        'workout_sets',
        'exercise_notes',
        'goal_targets',
        'body_metrics',
      ];

      for (final table in insertOrder) {
        final rows = dump[table] as List<dynamic>?;
        if (rows == null) continue;
        for (final row in rows) {
          await txn.insert(table, Map<String, dynamic>.from(row as Map));
        }
      }
    });
  }
}
