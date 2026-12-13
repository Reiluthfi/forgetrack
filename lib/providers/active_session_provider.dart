import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database_helper.dart';
import '../models/workout_session_model.dart';
import '../models/workout_template_model.dart';

class ActiveSessionState {
  final WorkoutSession? session;
  final int newlyAchievedPrCount;

  const ActiveSessionState({
    this.session,
    this.newlyAchievedPrCount = 0,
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
}

class ActiveSessionNotifier extends AsyncNotifier<ActiveSessionState> {
  @override
  Future<ActiveSessionState> build() async {
    final active = await DatabaseHelper.instance.getActiveSession();
    return ActiveSessionState(session: active);
  }

  Future<void> startEmptyWorkout({String name = 'Quick Workout'}) async {
    final newSession = WorkoutSession(
      name: name,
      startedAt: DateTime.now(),
      isActive: true,
    );
    final saved = await DatabaseHelper.instance.persistSession(newSession);
    state = AsyncData(ActiveSessionState(session: saved));
  }

  Future<void> startFromTemplate(WorkoutTemplate template) async {
    final db = DatabaseHelper.instance;
    final List<SessionExercise> sessionExercises = [];

    for (int i = 0; i < template.exercises.length; i++) {
      final tex = template.exercises[i];
      final savedNote = await db.getPinnedNote(tex.exerciseName);
      final lastSets = await db.getLastWorkoutSets(tex.exerciseName);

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
    state = AsyncData(ActiveSessionState(session: saved));
  }

  Future<void> updatePinnedNote(int exerciseIndex, String note) async {
    final current = state.valueOrNull?.session;
    if (current == null) return;

    final targetEx = current.exercises[exerciseIndex];
    await DatabaseHelper.instance.savePinnedNote(targetEx.exerciseName, note);

    final updatedExercises = [...current.exercises];
    updatedExercises[exerciseIndex] = targetEx.copyWith(pinnedNote: note);

    final saved = await DatabaseHelper.instance.persistSession(
      current.copyWith(exercises: updatedExercises),
    );
    state = AsyncData(ActiveSessionState(
      session: saved,
      newlyAchievedPrCount: state.valueOrNull?.newlyAchievedPrCount ?? 0,
    ));
  }

  /// Toggle status Done pada set dan jalankan Real-Time 1RM & PR Engine
  Future<bool> toggleSetCompletion(int exerciseIndex, int setIndex) async {
    final current = state.valueOrNull?.session;
    if (current == null) return false;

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

    final prevPrs = state.valueOrNull?.newlyAchievedPrCount ?? 0;
    state = AsyncData(ActiveSessionState(
      session: saved,
      newlyAchievedPrCount: achievedNewPr ? prevPrs + 1 : prevPrs,
    ));

    return achievedNewPr;
  }

  Future<WorkoutSession?> completeWorkout(int elapsedSeconds) async {
    final current = state.valueOrNull?.session;
    if (current == null) return null;

    final volume = state.valueOrNull?.liveTotalVolumeKg ?? 0.0;
    final completedSession = current.copyWith(
      completedAt: DateTime.now(),
      durationSeconds: elapsedSeconds,
      totalVolumeKg: volume,
      isActive: false,
    );

    final saved = await DatabaseHelper.instance.persistSession(completedSession);
    await DatabaseHelper.instance.syncTargetsAfterWorkout(saved);

    state = const AsyncData(ActiveSessionState(session: null));
    return saved;
  }

  Future<void> discardActiveWorkout() async {
    final current = state.valueOrNull?.session;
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