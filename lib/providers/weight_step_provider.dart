import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WeightStepNotifier extends Notifier<double> {
  static const String _key = 'custom_weight_step_kg';

  @override
  double build() {
    _load();
    return 1.0; // default awal bebas (bisa diubah user langsung di UI)
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble(_key);
    if (saved != null && saved > 0) {
      state = saved;
    }
  }

  Future<void> setStep(double newStep) async {
    if (newStep <= 0) return;
    state = newStep;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_key, newStep);
  }
}

final weightStepProvider =
    NotifierProvider<WeightStepNotifier, double>(
  WeightStepNotifier.new,
);