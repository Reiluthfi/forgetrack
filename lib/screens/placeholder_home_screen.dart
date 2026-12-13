import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/body_metric_provider.dart';
import '../providers/equipment_provider.dart';
import '../providers/history_provider.dart';
import '../providers/target_provider.dart';
import '../providers/template_provider.dart';

class PlaceholderHomeScreen extends ConsumerWidget {
  const PlaceholderHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final equipmentAsync = ref.watch(equipmentProvider);
    final templatesAsync = ref.watch(templateProvider);
    final historyAsync = ref.watch(historyProvider);
    final targetsAsync = ref.watch(targetProvider);
    final bodyAsync = ref.watch(bodyMetricProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Fase 1: Database & State Check')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _StatusTile(
            label: 'Equipment Seeded',
            value: equipmentAsync.when(
              data: (d) => '${d.equipmentList.length} alat, ${d.plates.length} ukuran plate',
              loading: () => 'Memuat...',
              error: (e, _) => 'Error: $e',
            ),
          ),
          _StatusTile(
            label: 'Workout Templates Seeded',
            value: templatesAsync.when(
              data: (d) => '${d.length} template (${d.map((e) => e.name).join(", ")})',
              loading: () => 'Memuat...',
              error: (e, _) => 'Error: $e',
            ),
          ),
          _StatusTile(
            label: 'Past Workout Logs',
            value: historyAsync.when(
              data: (d) => '${d.length} sesi tersimpan',
              loading: () => 'Memuat...',
              error: (e, _) => 'Error: $e',
            ),
          ),
          _StatusTile(
            label: 'Active Targets',
            value: targetsAsync.when(
              data: (d) => '${d.length} target aktif',
              loading: () => 'Memuat...',
              error: (e, _) => 'Error: $e',
            ),
          ),
          _StatusTile(
            label: 'Body Metrics Check-ins',
            value: bodyAsync.when(
              data: (d) => '${d.length} catatan tubuh',
              loading: () => 'Memuat...',
              error: (e, _) => 'Error: $e',
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  final String label;
  final String value;

  const _StatusTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(value),
        trailing: const Icon(Icons.check_circle, color: Colors.greenAccent),
      ),
    );
  }
}
