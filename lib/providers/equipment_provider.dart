import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database_helper.dart';
import '../models/equipment_model.dart';

class EquipmentState {
  final List<Equipment> equipmentList;
  final List<WeightPlate> plates;

  const EquipmentState({
    this.equipmentList = const [],
    this.plates = const [],
  });

  Map<double, int> calculatePlatesPerSide({
    required double targetTotalKg,
    required double tareWeightKg,
  }) {
    final remainingTotal = targetTotalKg - tareWeightKg;
    if (remainingTotal <= 0) return {};

    double perSide = remainingTotal / 2.0;
    final Map<double, int> result = {};

    final sortedPlates = [...plates]
      ..sort((a, b) => b.weightKg.compareTo(a.weightKg));

    for (final plate in sortedPlates) {
      final maxPairs = plate.countAvailable ~/ 2;
      if (maxPairs <= 0 || plate.weightKg <= 0) continue;

      final needed = (perSide / plate.weightKg).floor();
      final used = needed > maxPairs ? maxPairs : needed;
      if (used > 0) {
        result[plate.weightKg] = used;
        perSide = double.parse(
          (perSide - (used * plate.weightKg)).toStringAsFixed(3),
        );
      }
    }
    return result;
  }
}

class EquipmentNotifier extends AsyncNotifier<EquipmentState> {
  Future<void> refresh() async { ref.invalidateSelf(); await future; }

  @override
  Future<EquipmentState> build() async {
    return _load();
  }

  Future<EquipmentState> _load() async {
    final db = DatabaseHelper.instance;
    final eq = await db.getAllEquipment();
    final pl = await db.getAllPlates();
    return EquipmentState(equipmentList: eq, plates: pl);
  }

  Future<void> addOrUpdateEquipment(Equipment item) async {
    final db = DatabaseHelper.instance;
    if (item.id == null) {
      await db.insertEquipment(item);
    } else {
      await db.updateEquipment(item);
    }
    state = AsyncData(await _load());
  }

  Future<void> deleteEquipment(int id) async {
    await DatabaseHelper.instance.deleteEquipment(id);
    state = AsyncData(await _load());
  }

  Future<void> upsertPlate(WeightPlate plate) async {
    await DatabaseHelper.instance.upsertPlate(plate);
    state = AsyncData(await _load());
  }

  Future<void> deletePlate(int id) async {
    await DatabaseHelper.instance.deletePlate(id);
    state = AsyncData(await _load());
  }
}

final equipmentProvider =
    AsyncNotifierProvider<EquipmentNotifier, EquipmentState>(
  EquipmentNotifier.new,
);