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