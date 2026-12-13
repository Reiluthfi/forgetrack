import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker_offline/main.dart';
import 'package:gym_tracker_offline/models/goal_target_model.dart';
import 'package:gym_tracker_offline/models/workout_session_model.dart';
import 'package:gym_tracker_offline/models/workout_template_model.dart';
import 'package:gym_tracker_offline/providers/active_session_provider.dart';
import 'package:gym_tracker_offline/providers/body_metric_provider.dart';
import 'package:gym_tracker_offline/providers/equipment_provider.dart';
import 'package:gym_tracker_offline/providers/history_provider.dart';
import 'package:gym_tracker_offline/providers/target_provider.dart';
import 'package:gym_tracker_offline/providers/template_provider.dart';

void main() {
  testWidgets('Seluruh 5 Tab Navigasi Utama tampil dan responsif', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeSessionProvider.overrideWith(() => _FakeActiveSessionNotifier()),
          templateProvider.overrideWith(() => _FakeTemplateNotifier()),
          equipmentProvider.overrideWith(() => _FakeEquipmentNotifier()),
          historyProvider.overrideWith(() => _FakeHistoryNotifier()),
          targetProvider.overrideWith(() => _FakeTargetNotifier()),
          bodyMetricProvider.overrideWith(() => _FakeBodyMetricNotifier()),
        ],
        child: const GymTrackerApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Workout'), findsOneWidget);
    expect(find.text('Templates'), findsOneWidget);
    expect(find.text('Targets & Body'), findsOneWidget);
    expect(find.text('Equipment'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);

    await tester.tap(find.text('Equipment'));
    await tester.pumpAndSettle();
    expect(find.text('Equipment & Plates'), findsOneWidget);
  });
}

class _FakeActiveSessionNotifier extends ActiveSessionNotifier {
  @override
  Future<ActiveSessionState> build() async => const ActiveSessionState();
}

class _FakeTemplateNotifier extends TemplateNotifier {
  @override
  Future<List<WorkoutTemplate>> build() async => const [];
}

class _FakeEquipmentNotifier extends EquipmentNotifier {
  @override
  Future<EquipmentState> build() async => const EquipmentState();
}

class _FakeHistoryNotifier extends HistoryNotifier {
  @override
  Future<List<WorkoutSession>> build() async => const [];
}

class _FakeTargetNotifier extends TargetNotifier {
  @override
  Future<List<GoalTarget>> build() async => const [];
}

class _FakeBodyMetricNotifier extends BodyMetricNotifier {
  @override
  Future<BodyMetricState> build() async => const BodyMetricState();
}