import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database_helper.dart';
import '../models/workout_session_model.dart';
import '../models/workout_template_model.dart';
import '../services/wakelock_service.dart';

class ActiveSessionState {
  final WorkoutSession? session;
  final int newlyAchievedPrCount;
  final Map<String, List<WorkoutSet>> lastWorkoutCache;

  const ActiveSessionState({
    this.session,
    this.newlyAchievedPrCount = 0,
    this.lastWorkoutCache = const {},
  });

  bool get hasActiveSession => session != null;

  int get totalSetsCount {
    if (session == null) return 0;
    return session!.exercises.fold(0, (sum, ex) => sum + ex.sets.length);
  }

  int get completedSetsCount {
    if (session == null) return 0;
    return session!.exercises.fold(
      0,
      (sum, ex) => sum + ex.sets.where((s) => s.isCompleted).length,
    );
  }

  double get liveTotalVolumeKg {
    if (session == null) return 0.0;
    double total = 0.0;
    for (final ex in session!.exercises) {
      final multiplier = ex.isUnilateral ? 2.0 : 1.0;
      for (final s in ex.sets) {
        if (s.isCompleted) {
          total += s.weightKg * s.reps * multiplier;
        }
      }
    }
    return total;
  }

  ActiveSessionState copyWith({
    WorkoutSession? session,
    int? newlyAchievedPrCount,
    Map<String, List<WorkoutSet>>? lastWorkoutCache,
  }) {
    return ActiveSessionState(
      session: session ?? this.session,
      newlyAchievedPrCount: newlyAchievedPrCount ?? this.newlyAchievedPrCount,
      lastWorkoutCache: lastWorkoutCache ?? this.lastWorkoutCache,
    );
  }
}

class ActiveSessionNotifier extends AsyncNotifier<ActiveSessionState> {
  @override
  Future<ActiveSessionState> build() async {
    final db = DatabaseHelper.instance;
    final active = await db.getActiveSession();
    final Map<String, List<WorkoutSet>> cache = {};

    if (active != null) {
      await WakelockService.enable();
      for (final ex in active.exercises) {
        cache[ex.exerciseName] = await db.getLastWorkoutSets(ex.exerciseName);
      }
    }
    return ActiveSessionState(session: active, lastWorkoutCache: cache);
  }

  Future<void> startEmptyWorkout({String name = 'Quick Workout'}) async {
    await WakelockService.enable();
    final newSession = WorkoutSession(
      name: name,
      startedAt: DateTime.now(),
      isActive: true,
    );
    final saved = await DatabaseHelper.instance.persistSession(newSession);
    state = AsyncData(ActiveSessionState(session: saved));
  }

  Future<void> startFromTemplate(WorkoutTemplate template) async {
    await WakelockService.enable();
    final db = DatabaseHelper.instance;
    final List<SessionExercise> sessionExercises = [];
    final Map<String, List<WorkoutSet>> cache = {};

    for (int i = 0; i < template.exercises.length; i++) {
      final tex = template.exercises[i];
      final savedNote = await db.getPinnedNote(tex.exerciseName);
      final lastSets = await db.getLastWorkoutSets(tex.exerciseName);
      cache[tex.exerciseName] = lastSets;

      final List<WorkoutSet> initialSets = List.generate(tex.targetSets, (idx) {
        final prev = idx < lastSets.length ? lastSets[idx] : null;
        return WorkoutSet(
          sessionExerciseId: 0,
          setNumber: idx + 1,
          weightKg: prev?.weightKg ?? 0.0,
          reps: prev?.reps ?? 10,
          rpe: prev?.rpe,
          setType: 'Working',
          isCompleted: false,
        );
      });

      sessionExercises.add(SessionExercise(
        sessionId: 0,
        exerciseName: tex.exerciseName,
        muscleGroup: tex.muscleGroup,
        equipmentId: tex.defaultEquipmentId,
        restSeconds: tex.restSeconds,
        isUnilateral: tex.isUnilateral,
        supersetGroup: tex.supersetGroup,
        pinnedNote: savedNote ?? tex.pinnedNote,
        sortOrder: i,
        sets: initialSets,
      ));
    }

    final newSession = WorkoutSession(
      templateId: template.id,
      name: template.name,
      startedAt: DateTime.now(),
      isActive: true,
      exercises: sessionExercises,
    );

    final saved = await db.persistSession(newSession);
    state = AsyncData(ActiveSessionState(
      session: saved,
      lastWorkoutCache: cache,
    ));
  }

  Future<void> addExerciseToSession({
    required String exerciseName,
    required String muscleGroup,
    int? equipmentId,
    int restSeconds = 90,
    bool isUnilateral = false,
    String? supersetGroup,
  }) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null) return;

    final db = DatabaseHelper.instance;
    final savedNote = await db.getPinnedNote(exerciseName);
    final lastSets = await db.getLastWorkoutSets(exerciseName);

    final initialSets = lastSets.isNotEmpty
        ? lastSets
            .asMap()
            .entries
            .map((e) => WorkoutSet(
                  sessionExerciseId: 0,
                  setNumber: e.key + 1,
                  weightKg: e.value.weightKg,
                  reps: e.value.reps,
                  rpe: e.value.rpe,
                ))
            .toList()
        : [
            const WorkoutSet(
              sessionExerciseId: 0,
              setNumber: 1,
              weightKg: 20.0,
              reps: 10,
            ),
          ];

    final newEx = SessionExercise(
      sessionId: current.id ?? 0,
      exerciseName: exerciseName.trim(),
      muscleGroup: muscleGroup,
      equipmentId: equipmentId,
      restSeconds: restSeconds,
      isUnilateral: isUnilateral,
      supersetGroup: supersetGroup,
      pinnedNote: savedNote,
      sortOrder: current.exercises.length,
      sets: initialSets,
    );

    final updatedExercises = [...current.exercises, newEx];
    final saved = await db.persistSession(
      current.copyWith(exercises: updatedExercises),
    );

    final nextCache = Map<String, List<WorkoutSet>>.from(
      currentState?.lastWorkoutCache ?? {},
    )..[exerciseName.trim()] = lastSets;

    state = AsyncData(ActiveSessionState(
      session: saved,
      newlyAchievedPrCount: currentState?.newlyAchievedPrCount ?? 0,
      lastWorkoutCache: nextCache,
    ));
  }

  Future<void> removeExercise(int exerciseIndex) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null) return;

    final updatedExercises = [...current.exercises]..removeAt(exerciseIndex);
    final saved = await DatabaseHelper.instance.persistSession(
      current.copyWith(exercises: updatedExercises),
    );
    state = AsyncData(currentState!.copyWith(session: saved));
  }

  Future<void> toggleUnilateral(int exerciseIndex) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null) return;

    final ex = current.exercises[exerciseIndex];
    final updatedExercises = [...current.exercises];
    updatedExercises[exerciseIndex] =
        ex.copyWith(isUnilateral: !ex.isUnilateral);

    final saved = await DatabaseHelper.instance.persistSession(
      current.copyWith(exercises: updatedExercises),
    );
    state = AsyncData(currentState!.copyWith(session: saved));
  }

  Future<void> updateExerciseEquipment(int exerciseIndex, int? equipmentId) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null) return;

    final ex = current.exercises[exerciseIndex];
    final updatedExercises = [...current.exercises];
    updatedExercises[exerciseIndex] = ex.copyWith(equipmentId: equipmentId);

    final saved = await DatabaseHelper.instance.persistSession(
      current.copyWith(exercises: updatedExercises),
    );
    state = AsyncData(currentState!.copyWith(session: saved));
  }

  Future<void> updatePinnedNote(int exerciseIndex, String note) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null) return;

    final targetEx = current.exercises[exerciseIndex];
    await DatabaseHelper.instance.savePinnedNote(targetEx.exerciseName, note);

    final updatedExercises = [...current.exercises];
    updatedExercises[exerciseIndex] = targetEx.copyWith(pinnedNote: note);

    final saved = await DatabaseHelper.instance.persistSession(
      current.copyWith(exercises: updatedExercises),
    );
    state = AsyncData(currentState!.copyWith(session: saved));
  }

  Future<void> copyLastWorkoutForExercise(int exerciseIndex) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null) return;

    final ex = current.exercises[exerciseIndex];
    final lastSets = currentState?.lastWorkoutCache[ex.exerciseName] ?? [];
    if (lastSets.isEmpty) return;

    final copiedSets = lastSets
        .asMap()
        .entries
        .map((e) => WorkoutSet(
              sessionExerciseId: ex.id ?? 0,
              setNumber: e.key + 1,
              weightKg: e.value.weightKg,
              reps: e.value.reps,
              rpe: e.value.rpe,
              setType: e.value.setType,
              isCompleted: false,
            ))
        .toList();

    final updatedExercises = [...current.exercises];
    updatedExercises[exerciseIndex] = ex.copyWith(sets: copiedSets);

    final saved = await DatabaseHelper.instance.persistSession(
      current.copyWith(exercises: updatedExercises),
    );
    state = AsyncData(currentState!.copyWith(session: saved));
  }

  Future<void> addSet(int exerciseIndex) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null) return;

    final ex = current.exercises[exerciseIndex];
    final last = ex.sets.isNotEmpty ? ex.sets.last : null;

    final newSet = WorkoutSet(
      sessionExerciseId: ex.id ?? 0,
      setNumber: ex.sets.length + 1,
      weightKg: last?.weightKg ?? 20.0,
      reps: last?.reps ?? 10,
      rpe: last?.rpe,
      setType: 'Working',
    );

    final updatedExercises = [...current.exercises];
    updatedExercises[exerciseIndex] = ex.copyWith(sets: [...ex.sets, newSet]);

    final saved = await DatabaseHelper.instance.persistSession(
      current.copyWith(exercises: updatedExercises),
    );
    state = AsyncData(currentState!.copyWith(session: saved));
  }

Future<void> addWarmupSets(
    int exerciseIndex,
    List<({double weightKg, int reps})> plans,
  ) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null || plans.isEmpty) return;

    final ex = current.exercises[exerciseIndex];
    final startNum = ex.sets.length + 1;

    final newSets = List.generate(plans.length, (i) {
      final p = plans[i];
      return WorkoutSet(
        sessionExerciseId: ex.id ?? 0,
        setNumber: startNum + i,
        weightKg: p.weightKg,
        reps: p.reps,
        setType: 'Warm-up',
      );
    });

    final updatedExercises = [...current.exercises];
    updatedExercises[exerciseIndex] = ex.copyWith(
      sets: [...ex.sets, ...newSets],
    );

    final saved = await DatabaseHelper.instance.persistSession(
      current.copyWith(exercises: updatedExercises),
    );
    state = AsyncData(currentState!.copyWith(session: saved));
  }
  
  Future<void> removeSet(int exerciseIndex, int setIndex) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null) return;

    final ex = current.exercises[exerciseIndex];
    final updatedSets = [...ex.sets]..removeAt(setIndex);

    final updatedExercises = [...current.exercises];
    updatedExercises[exerciseIndex] = ex.copyWith(sets: updatedSets);

    final saved = await DatabaseHelper.instance.persistSession(
      current.copyWith(exercises: updatedExercises),
    );
    state = AsyncData(currentState!.copyWith(session: saved));
  }

  Future<void> updateSetValues(
    int exerciseIndex,
    int setIndex, {
    double? weightKg,
    int? reps,
    double? rpe,
    String? setType,
  }) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null) return;

    final ex = current.exercises[exerciseIndex];
    final st = ex.sets[setIndex];

    final nextWeight = weightKg ?? st.weightKg;
    final nextReps = reps ?? st.reps;
    final est1Rm = st.isCompleted
        ? WorkoutSet.calculate1RM(nextWeight, nextReps)
        : st.estimated1Rm;

    final updatedSets = [...ex.sets];
    updatedSets[setIndex] = st.copyWith(
      weightKg: nextWeight,
      reps: nextReps,
      rpe: rpe ?? st.rpe,
      setType: setType ?? st.setType,
      estimated1Rm: est1Rm,
    );

    final updatedExercises = [...current.exercises];
    updatedExercises[exerciseIndex] = ex.copyWith(sets: updatedSets);

    final saved = await DatabaseHelper.instance.persistSession(
      current.copyWith(exercises: updatedExercises),
    );
    state = AsyncData(currentState!.copyWith(session: saved));
  }

  /// Toggle status Done pada set, jalankan PR Engine, & tentukan apakah Rest Timer harus jalan
  Future<({bool isNewPr, bool shouldStartRestTimer})> toggleSetCompletion(
    int exerciseIndex,
    int setIndex,
  ) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null) {
      return (isNewPr: false, shouldStartRestTimer: false);
    }

    final ex = current.exercises[exerciseIndex];
    final st = ex.sets[setIndex];
    final nextCompleted = !st.isCompleted;

    bool achievedNewPr = false;
    double est1Rm = 0.0;

    if (nextCompleted && st.weightKg > 0 && st.reps > 0) {
      est1Rm = WorkoutSet.calculate1RM(st.weightKg, st.reps);
      final bests = await DatabaseHelper.instance
          .getExerciseHistoricalBests(ex.exerciseName);

      final setVolume = st.weightKg * st.reps;
      if (st.weightKg > bests.maxWeight ||
          est1Rm > bests.max1Rm ||
          setVolume > bests.maxVolume) {
        achievedNewPr = true;
      }
    }

    final updatedSets = [...ex.sets];
    updatedSets[setIndex] = st.copyWith(
      isCompleted: nextCompleted,
      estimated1Rm: est1Rm,
      isPr: achievedNewPr,
    );

    final updatedExercises = [...current.exercises];
    updatedExercises[exerciseIndex] = ex.copyWith(sets: updatedSets);

    final saved = await DatabaseHelper.instance.persistSession(
      current.copyWith(exercises: updatedExercises),
    );

    final prevPrs = currentState?.newlyAchievedPrCount ?? 0;
    state = AsyncData(currentState!.copyWith(
      session: saved,
      newlyAchievedPrCount: achievedNewPr ? prevPrs + 1 : prevPrs,
    ));

    // Aturan Superset SPEC.md: Rest Timer hanya otomatis jalan jika bukan superset,
    // ATAU merupakan latihan terakhir pada grup superset tersebut.
    bool shouldRest = false;
    if (nextCompleted && ex.restSeconds > 0) {
      if (ex.supersetGroup == null || ex.supersetGroup!.isEmpty) {
        shouldRest = true;
      } else {
        final isLastInSuperset = exerciseIndex == current.exercises.length - 1 ||
            current.exercises[exerciseIndex + 1].supersetGroup !=
                ex.supersetGroup;
        shouldRest = isLastInSuperset;
      }
    }

    return (isNewPr: achievedNewPr, shouldStartRestTimer: shouldRest);
  }

  Future<WorkoutSession?> completeWorkout(int elapsedSeconds) async {
    final currentState = state.value;
    final current = currentState?.session;
    if (current == null) return null;

    await WakelockService.disable();

    final volume = currentState?.liveTotalVolumeKg ?? 0.0;
    final completedSession = current.copyWith(
      completedAt: DateTime.now(),
      durationSeconds: elapsedSeconds,
      totalVolumeKg: volume,
      isActive: false,
    );

    final saved =
        await DatabaseHelper.instance.persistSession(completedSession);
    await DatabaseHelper.instance.syncTargetsAfterWorkout(saved);

    state = const AsyncData(ActiveSessionState(session: null));
    return saved;
  }

  Future<void> discardActiveWorkout() async {
    await WakelockService.disable();
    final current = state.value?.session;
    if (current?.id != null) {
      await DatabaseHelper.instance.deleteSession(current!.id!);
    }
    state = const AsyncData(ActiveSessionState(session: null));
  }
}

final activeSessionProvider =
    AsyncNotifierProvider<ActiveSessionNotifier, ActiveSessionState>(
  ActiveSessionNotifier.new,
);