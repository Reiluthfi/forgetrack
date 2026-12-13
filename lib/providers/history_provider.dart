import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database_helper.dart';
import '../models/workout_session_model.dart';

typedef MuscleSetMap = Map<String, int>;

class HistoryNotifier extends AsyncNotifier<List<WorkoutSession>> {
  @override
  Future<List<WorkoutSession>> build() async {
    return DatabaseHelper.instance.getCompletedSessions();
  }

  Future<void> refresh() async {
    state = AsyncData(await DatabaseHelper.instance.getCompletedSessions());
  }

  Future<void> deleteSession(int id) async {
    await DatabaseHelper.instance.deleteSession(id);
    await refresh();
  }
}

final historyProvider =
    AsyncNotifierProvider<HistoryNotifier, List<WorkoutSession>>(
  HistoryNotifier.new,
);

final weeklyMuscleVolumeProvider = FutureProvider<MuscleSetMap>((ref) async {
  ref.watch(historyProvider);
  return DatabaseHelper.instance.getWeeklyWorkingSetsByMuscle();
});

final weeklyMuscleSetsProvider =
    FutureProvider<Map<String, int>>((ref) async {
  final sessions = await ref.watch(historyProvider.future);
  final cutoff = DateTime.now().subtract(const Duration(days: 7));
  final Map<String, int> counts = {
    'Chest': 0,
    'Back': 0,
    'Legs': 0,
    'Shoulders': 0,
    'Arms': 0,
    'Core': 0,
  };

  for (final session in sessions) {
    final dt = session.completedAt ?? session.startedAt;
    if (dt.isBefore(cutoff)) continue;
    for (final ex in session.exercises) {
      final workingSets =
          ex.sets.where((s) => s.isCompleted && s.setType != 'Warm-up').length;
      counts[ex.muscleGroup] = (counts[ex.muscleGroup] ?? 0) + workingSets;
    }
  }
  return counts;
});