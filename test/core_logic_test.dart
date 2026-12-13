import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker_offline/models/equipment_model.dart';
import 'package:gym_tracker_offline/models/workout_session_model.dart';
import 'package:gym_tracker_offline/providers/body_metric_provider.dart';
import 'package:gym_tracker_offline/providers/equipment_provider.dart';
import 'package:gym_tracker_offline/models/body_metric_model.dart';

void main() {
  group('1. Rumus 1RM & Volume Latihan', () {
    test('Estimasi 1RM Epley untuk 100kg x 5 reps adalah ~116.67kg', () {
      final oneRm = WorkoutSet.calculate1RM(100.0, 5);
      expect(oneRm, closeTo(116.67, 0.05));
    });

    test('Estimasi 1RM untuk 1 rep sama dengan beban itu sendiri', () {
      expect(WorkoutSet.calculate1RM(85.0, 1), 85.0);
    });
  });

  group('2. Smart Weight & Reverse Plate Calculator', () {
    final eqState = EquipmentState(
      equipmentList: const [
        Equipment(id: 1, name: 'Olympic Barbell', tareWeightKg: 20.0, category: 'Barbell'),
        Equipment(id: 2, name: 'Smith Machine', tareWeightKg: 15.0, category: 'Machine'),
      ],
      plates: const [
        WeightPlate(id: 1, weightKg: 20.0, countAvailable: 4),
        WeightPlate(id: 2, weightKg: 10.0, countAvailable: 4),
        WeightPlate(id: 3, weightKg: 5.0, countAvailable: 4),
        WeightPlate(id: 4, weightKg: 2.5, countAvailable: 4),
        WeightPlate(id: 5, weightKg: 1.25, countAvailable: 4),
      ],
    );

    test('Reverse Plate untuk target 100kg pada Olympic Bar (20kg) menghasilkan 2x 20kg per sisi', () {
      final breakdown = eqState.calculatePlatesPerSide(
        targetTotalKg: 100.0,
        tareWeightKg: 20.0,
      );
      expect(breakdown[20.0], 2);
      expect(breakdown.length, 1);
    });

    test('Reverse Plate untuk target 62.5kg pada Smith Machine (15kg) menghasilkan 20kg + 2.5kg + 1.25kg per sisi', () {
      final breakdown = eqState.calculatePlatesPerSide(
        targetTotalKg: 62.5,
        tareWeightKg: 15.0,
      );
      expect(breakdown[20.0], 1);
      expect(breakdown[2.5], 1);
      expect(breakdown[1.25], 1);
    });
  });

  group('3. Kalkulator BMI & Body Metric State', () {
    test('BMI untuk berat 70kg dan tinggi 175cm adalah ~22.86', () {
      final state = BodyMetricState(
        heightCm: 175.0,
        records: [
          BodyMetric(recordedAt: DateTime(2026, 12, 13), weightKg: 70.0),
        ],
      );
      expect(state.latestBmi, closeTo(22.86, 0.05));
    });
  });
}