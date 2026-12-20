import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/equipment_model.dart';
import '../providers/equipment_provider.dart';
import '../theme/app_theme.dart';

class SmartWeightCalculatorSheet extends ConsumerStatefulWidget {
  final double initialWeightKg;
  final int? initialEquipmentId;
  final void Function(double trueTotalWeightKg, int? selectedEquipmentId) onApply;

  const SmartWeightCalculatorSheet({
    super.key,
    required this.initialWeightKg,
    this.initialEquipmentId,
    required this.onApply,
  });

  @override
  ConsumerState<SmartWeightCalculatorSheet> createState() =>
      _SmartWeightCalculatorSheetState();
}

class _SmartWeightCalculatorSheetState
    extends ConsumerState<SmartWeightCalculatorSheet> {
  int _modeIndex = 0; // 0: Plates + Bar, 1: Direct Total, 2: Reverse Plate
  int? _selectedEquipmentId;

  // Mode 0: Plates + Bar
  bool _isPerSide = true;
  double _addedPlateWeight = 20.0;

  // Mode 1: Direct Total
  late TextEditingController _directController;

  // Mode 2: Reverse Calculator
  late TextEditingController _reverseTargetController;

  @override
  void initState() {
    super.initState();
    _selectedEquipmentId = widget.initialEquipmentId;
    final startWeight =
        widget.initialWeightKg > 0 ? widget.initialWeightKg : 40.0;
    _directController =
        TextEditingController(text: _fmt(startWeight));
    _reverseTargetController =
        TextEditingController(text: _fmt(startWeight));
  }

  @override
  void dispose() {
    _directController.dispose();
    _reverseTargetController.dispose();
    super.dispose();
  }

  String _fmt(double val) {
    return val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(2);
  }

  Equipment? _resolveEquipment(List<Equipment> list) {
    if (list.isEmpty) return null;
    if (_selectedEquipmentId != null) {
      final found = list.where((e) => e.id == _selectedEquipmentId);
      if (found.isNotEmpty) return found.first;
    }
    return list.first;
  }

  double _computeTrueTotal(Equipment? eq) {
    final tare = eq?.tareWeightKg ?? 0.0;
    if (_modeIndex == 0) {
      final platesTotal =
          _isPerSide ? (_addedPlateWeight * 2.0) : _addedPlateWeight;
      return tare + platesTotal;
    } else if (_modeIndex == 1) {
      return double.tryParse(_directController.text.replaceAll(',', '.')) ??
          0.0;
    } else {
      return double.tryParse(
              _reverseTargetController.text.replaceAll(',', '.')) ??
          0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final eqAsync = ref.watch(equipmentProvider);

    return eqAsync.when(
      loading: () => const SizedBox(
        height: 280,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Error memuat peralatan: $e'),
      ),
      data: (eqState) {
        final selectedEq = _resolveEquipment(eqState.equipmentList);
        final tare = selectedEq?.tareWeightKg ?? 0.0;
        final trueTotal = _computeTrueTotal(selectedEq);

        final reverseBreakdown = eqState.calculatePlatesPerSide(
          targetTotalKg: trueTotal,
          tareWeightKg: tare,
        );

        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Smart Weight Calculator',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.accentCyan.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.accentCyan),
                      ),
                      child: Text(
                        'Total: ${_fmt(trueTotal)} kg',
                        style: const TextStyle(
                          color: AppTheme.accentCyan,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Pilih Bar / Mesin (Tare Weight)
                DropdownButtonFormField<int>(
                  initialValue: selectedEq?.id,
                  decoration: InputDecoration(
                    labelText: 'Bar / Mesin (Tare Weight)',
                    filled: true,
                    fillColor: AppTheme.surfaceElevated,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: eqState.equipmentList.map((eq) {
                    return DropdownMenuItem<int>(
                      value: eq.id,
                      child: Text(
                        '${eq.name} (Tare: ${_fmt(eq.tareWeightKg)} kg)',
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedEquipmentId = val);
                  },
                ),
                const SizedBox(height: 14),

                // 3 Mode Switcher
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Plates+Bar')),
                    ButtonSegment(value: 1, label: Text('Direct')),
                    ButtonSegment(value: 2, label: Text('Reverse')),
                  ],
                  selected: {_modeIndex},
                  onSelectionChanged: (set) {
                    HapticFeedback.selectionClick();
                    setState(() => _modeIndex = set.first);
                  },
                ),
                const SizedBox(height: 18),

                if (_modeIndex == 0) ...[
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Per Sisi (x2)')),
                          selected: _isPerSide,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _isPerSide = true);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Total Plates')),
                          selected: !_isPerSide,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _isPerSide = false);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _isPerSide
                              ? 'Beban Plate Per Sisi: ${_fmt(_addedPlateWeight)} kg'
                              : 'Total Semua Plate: ${_fmt(_addedPlateWeight)} kg',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Rumus: ${_fmt(tare)} kg (Tare) + ${_fmt(_isPerSide ? _addedPlateWeight * 2 : _addedPlateWeight)} kg (Plates)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white60,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final delta in [-10.0, -5.0, - 0.25, -1.25, 1.25, 2.5, 5.0, 10.0])
                              SizedBox(
                                height: 48,
                                child: OutlinedButton(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _addedPlateWeight =
                                          (_addedPlateWeight + delta)
                                              .clamp(0.0, 500.0);
                                    });
                                  },
                                  child: Text(
                                    delta > 0 ? '+${_fmt(delta)}' : _fmt(delta),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: delta > 0
                                          ? AppTheme.accentGreen
                                          : AppTheme.accentCoral,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ] else if (_modeIndex == 1) ...[
                  TextField(
                    controller: _directController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800),
                    decoration: InputDecoration(
                      labelText: 'Total Beban Langsung (kg)',
                      suffixText: 'kg',
                      filled: true,
                      fillColor: AppTheme.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ] else ...[
                  TextField(
                    controller: _reverseTargetController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800),
                    decoration: InputDecoration(
                      labelText: 'Target True Total Weight (kg)',
                      suffixText: 'kg',
                      filled: true,
                      fillColor: AppTheme.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pasang di MASING-MASING SISI (setelah bar ${_fmt(tare)} kg):',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (trueTotal <= tare)
                          const Text(
                            'Target lebih kecil atau sama dengan berat bar kosong (tanpa plate).',
                            style: TextStyle(color: Colors.white54),
                          )
                        else if (reverseBreakdown.isEmpty)
                          const Text(
                            'Tidak ada kombinasi plate yang cocok dengan stok tersedia.',
                            style: TextStyle(color: AppTheme.accentAmber),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: reverseBreakdown.entries.map((entry) {
                              return Chip(
                                backgroundColor:
                                    AppTheme.accentCyan.withValues(alpha: 0.16),
                                side: const BorderSide(
                                    color: AppTheme.accentCyan),
                                label: Text(
                                  '${entry.value}x  ${_fmt(entry.key)} kg',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    widget.onApply(trueTotal, selectedEq?.id);
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: Text('Gunakan Beban ${_fmt(trueTotal)} kg'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

