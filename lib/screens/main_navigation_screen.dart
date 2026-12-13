import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/body_metric_provider.dart';
import '../providers/target_provider.dart';
import '../theme/app_theme.dart';
import 'equipment_screen.dart';
import 'history_screen.dart';
import 'templates_screen.dart';
import 'workout_screen.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const WorkoutScreen(),
      TemplatesScreen(
        onStartWorkoutNavigate: () {
          setState(() => _currentIndex = 0);
        },
      ),
      const _TargetsBodyPlaceholderTab(),
      const EquipmentScreen(),
      const HistoryScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          HapticFeedback.selectionClick();
          setState(() => _currentIndex = idx);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center_rounded),
            label: 'Workout',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt_rounded),
            label: 'Templates',
          ),
          NavigationDestination(
            icon: Icon(Icons.track_changes_outlined),
            selectedIcon: Icon(Icons.track_changes_rounded),
            label: 'Targets & Body',
          ),
          NavigationDestination(
            icon: Icon(Icons.hardware_outlined),
            selectedIcon: Icon(Icons.hardware_rounded),
            label: 'Equipment',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
        ],
      ),
    );
  }
}

class _TargetsBodyPlaceholderTab extends ConsumerWidget {
  const _TargetsBodyPlaceholderTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final targetsAsync = ref.watch(targetProvider);
    final metricsAsync = ref.watch(bodyMetricProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Targets & Body')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('ACTIVE TARGETS',
              style: TextStyle(fontSize: 12, color: Colors.white60)),
          const SizedBox(height: 8),
          targetsAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (targets) => Column(
              children: targets
                  .map((t) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(t.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              '${t.currentValue} / ${t.targetValue} ${t.unit}'),
                          trailing: Text(
                            '${(t.progressRatio * 100).round()}%',
                            style: const TextStyle(
                                color: AppTheme.accentCyan,
                                fontWeight: FontWeight.w800),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),
          const Text('BODY METRICS TERAKHIR',
              style: TextStyle(fontSize: 12, color: Colors.white60)),
          const SizedBox(height: 8),
          metricsAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (metrics) => Column(
              children: metrics
                  .map((m) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(
                              'BB: ${m.weightKg ?? "-"} kg \u2022 Perut: ${m.waistNavelCm ?? "-"} cm'),
                          subtitle: Text('Lengan: ${m.armCm ?? "-"} cm'),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}
