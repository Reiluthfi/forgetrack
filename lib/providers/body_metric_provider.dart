import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database_helper.dart';
import '../models/body_metric_model.dart';
import 'target_provider.dart';

class BodyMetricNotifier extends AsyncNotifier<List<BodyMetric>> {
  @override
  Future<List<BodyMetric>> build() async {
    return DatabaseHelper.instance.getAllBodyMetrics();
  }

  Future<void> addMetric(BodyMetric metric) async {
    await DatabaseHelper.instance.insertBodyMetric(metric);
    state = AsyncData(await DatabaseHelper.instance.getAllBodyMetrics());
    await ref.read(targetProvider.notifier).refresh();
  }

  Future<void> deleteMetric(int id) async {
    await DatabaseHelper.instance.deleteBodyMetric(id);
    state = AsyncData(await DatabaseHelper.instance.getAllBodyMetrics());
  }
}

final bodyMetricProvider =
    AsyncNotifierProvider<BodyMetricNotifier, List<BodyMetric>>(
  BodyMetricNotifier.new,
);