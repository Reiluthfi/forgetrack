import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';
import '../models/body_metric_model.dart';

class BodyMetricState {
  final List<BodyMetric> records;
  final double heightCm;

  const BodyMetricState({
    this.records = const [],
    this.heightCm = 170.0,
  });

  BodyMetric? get latest => records.isNotEmpty ? records.first : null;

  double? get latestBmi {
    final w = latest?.weightKg;
    if (w == null || w <= 0 || heightCm <= 0) return null;
    final hMeter = heightCm / 100.0;
    return w / (hMeter * hMeter);
  }
}

class BodyMetricNotifier extends AsyncNotifier<BodyMetricState> {
  static const String _heightKey = 'user_height_cm';

  @override
  Future<BodyMetricState> build() async {
    return _load();
  }

  Future<BodyMetricState> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final h = prefs.getDouble(_heightKey) ?? 170.0;
    final list = await DatabaseHelper.instance.getAllBodyMetrics();
    return BodyMetricState(records: list, heightCm: h);
  }

  Future<void> refresh() async {
    state = AsyncData(await _load());
  }

  Future<void> updateHeight(double cm) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_heightKey, cm);
    final currentRecords = state.value?.records ??
        await DatabaseHelper.instance.getAllBodyMetrics();
    state = AsyncData(BodyMetricState(records: currentRecords, heightCm: cm));
  }

  Future<void> addMetric(BodyMetric metric) async {
    await DatabaseHelper.instance.insertBodyMetric(metric);
    await refresh();
  }

  Future<void> deleteMetric(int id) async {
    await DatabaseHelper.instance.deleteBodyMetric(id);
    await refresh();
  }
}

final bodyMetricProvider =
    AsyncNotifierProvider<BodyMetricNotifier, BodyMetricState>(
  BodyMetricNotifier.new,
);