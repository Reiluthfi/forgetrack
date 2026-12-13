import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database_helper.dart';
import '../models/workout_template_model.dart';

class TemplateNotifier extends AsyncNotifier<List<WorkoutTemplate>> {
  Future<void> refresh() async { ref.invalidateSelf(); await future; }

  @override
  Future<List<WorkoutTemplate>> build() async {
    return DatabaseHelper.instance.getAllTemplates();
  }

  Future<void> saveTemplate(WorkoutTemplate template) async {
    await DatabaseHelper.instance.saveTemplate(template);
    state = AsyncData(await DatabaseHelper.instance.getAllTemplates());
  }

  Future<void> duplicateTemplate(WorkoutTemplate original) async {
    final copy = original.copyWith(
      id: null,
      name: '${original.name} (Copy)',
    );
    await saveTemplate(copy);
  }

  Future<void> deleteTemplate(int id) async {
    await DatabaseHelper.instance.deleteTemplate(id);
    state = AsyncData(await DatabaseHelper.instance.getAllTemplates());
  }
}

final templateProvider =
    AsyncNotifierProvider<TemplateNotifier, List<WorkoutTemplate>>(
  TemplateNotifier.new,
);