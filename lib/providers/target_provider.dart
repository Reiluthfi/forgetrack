import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database_helper.dart';
import '../models/goal_target_model.dart';

class TargetNotifier extends AsyncNotifier<List<GoalTarget>> {
  @override
  Future<List<GoalTarget>> build() async {
    return DatabaseHelper.instance.getAllTargets();
  }

  Future<void> addTarget(GoalTarget target) async {
    await DatabaseHelper.instance.insertTarget(target);
    state = AsyncData(await DatabaseHelper.instance.getAllTargets());
  }

  Future<void> updateTarget(GoalTarget target) async {
    await DatabaseHelper.instance.updateTarget(target);
    state = AsyncData(await DatabaseHelper.instance.getAllTargets());
  }

  Future<void> deleteTarget(int id) async {
    await DatabaseHelper.instance.deleteTarget(id);
    state = AsyncData(await DatabaseHelper.instance.getAllTargets());
  }

  Future<void> refresh() async {
    state = AsyncData(await DatabaseHelper.instance.getAllTargets());
  }
}

final targetProvider =
    AsyncNotifierProvider<TargetNotifier, List<GoalTarget>>(
  TargetNotifier.new,
);