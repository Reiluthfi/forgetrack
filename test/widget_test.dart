import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker_offline/main.dart';

void main() {
  testWidgets('App renders main navigation', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: GymTrackerApp()));
    expect(find.text('Workout'), findsOneWidget);
  });
}