import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/equipment_model.dart';
import '../providers/equipment_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/smart_weight_calculator_sheet.dart';

class EquipmentScreen extends ConsumerWidget {
  const EquipmentScreen({super.key});

  String _fmt(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eqAsync = ref.watch(equipmentProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Equipment & Plates'),
        actions: [
          IconButton(
            tooltip: 'Buka Kalkulator Beban',
            icon: const Icon(Icons.calculate_rounded, color: AppTheme.accentCyan),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: AppTheme.surface,
                builder: (_) => SmartWeightCalculatorSheet(
                  initialWeightKg: 60,
                  onApply: (_, __) {},
                ),
              );
            },
          ),
        ],
      ),
      body: eqAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (data) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'BAR & MESIN (TARE WEIGHT)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: Colors.white60,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showEquipmentDialog(context, ref),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Tambah Alat'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...data.equipmentList.map((eq) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: CircleAvatar(
                      backgroundColor:
                          AppTheme.accentCyan.withValues(alpha: 0.14),
                      child: const Icon(Icons.fitness_center_rounded,
                          color: AppTheme.accentCyan, size: 20),
                    ),
                    title: Text(
                      eq.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${eq.category} \u2022 Tare: ${_fmt(eq.tareWeightKg)} kg',
                      style: const TextStyle(color: Colors.white60),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () =>
                              _showEquipmentDialog(context, ref, existing: eq),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 20, color: AppTheme.accentCoral),
                          onPressed: () async {
                            if (eq.id != null) {
                              HapticFeedback.mediumImpact();
                              await ref
                                  .read(equipmentProvider.notifier)
                                  .deleteEquipment(eq.id!);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'STOK PIRINGAN BEBAN (PLATES)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: Colors.white60,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showPlateDialog(context, ref),
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                    label: const Text('Tambah Plate'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: data.plates.map((plate) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () =>
                        _showPlateDialog(context, ref, existing: plate),
                    child: Container(
                      width: (MediaQuery.of(context).size.width - 52) / 3,
                      padding: const EdgeInsets.symmetric(
                          vertical: 14, horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${_fmt(plate.weightKg)} kg',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.accentCyan,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${plate.countAvailable} keping',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showEquipmentDialog(
    BuildContext context,
    WidgetRef ref, {
    Equipment? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final tareCtrl = TextEditingController(
        text: existing != null ? _fmt(existing.tareWeightKg) : '20');
    String category = existing?.category ?? 'Barbell';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: Text(existing == null ? 'Tambah Bar / Mesin' : 'Edit Alat'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama Alat'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: tareCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Berat Kosong / Tare (kg)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: const [
                  DropdownMenuItem(value: 'Barbell', child: Text('Barbell')),
                  DropdownMenuItem(value: 'Machine', child: Text('Machine')),
                  DropdownMenuItem(
                      value: 'Free Weight', child: Text('Free Weight')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => category = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final tare =
                    double.tryParse(tareCtrl.text.replaceAll(',', '.')) ?? 0.0;
                if (name.isEmpty) return;

                await ref.read(equipmentProvider.notifier).addOrUpdateEquipment(
                      Equipment(
                        id: existing?.id,
                        name: name,
                        tareWeightKg: tare,
                        category: category,
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPlateDialog(
    BuildContext context,
    WidgetRef ref, {
    WeightPlate? existing,
  }) async {
    final weightCtrl = TextEditingController(
        text: existing != null ? _fmt(existing.weightKg) : '');
    final countCtrl = TextEditingController(
        text: existing != null ? existing.countAvailable.toString() : '4');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(existing == null ? 'Tambah Ukuran Plate' : 'Edit Stok Plate'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: weightCtrl,
              enabled: existing == null,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Berat Plate (kg)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: countCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Jumlah Keping Tersedia'),
            ),
          ],
        ),
        actions: [
          if (existing?.id != null)
            TextButton(
              onPressed: () async {
                await ref
                    .read(equipmentProvider.notifier)
                    .deletePlate(existing!.id!);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Hapus',
                  style: TextStyle(color: AppTheme.accentCoral)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final w =
                  double.tryParse(weightCtrl.text.replaceAll(',', '.')) ?? 0.0;
              final c = int.tryParse(countCtrl.text) ?? 4;
              if (w <= 0) return;

              await ref.read(equipmentProvider.notifier).upsertPlate(
                    WeightPlate(
                      id: existing?.id,
                      weightKg: w,
                      countAvailable: c,
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

