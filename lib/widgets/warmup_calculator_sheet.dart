import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class WarmupSetPlan {
  final double percent;
  final double weightKg;
  final int reps;
  final String note;

  const WarmupSetPlan({
    required this.percent,
    required this.weightKg,
    required this.reps,
    required this.note,
  });
}

Future<List<WarmupSetPlan>?> showWarmupCalculatorSheet({
  required BuildContext context,
  required String exerciseName,
  required double initialWorkingWeightKg,
}) {
  return showModalBottomSheet<List<WarmupSetPlan>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _WarmupCalculatorSheet(
      exerciseName: exerciseName,
      initialWorkingWeightKg: initialWorkingWeightKg,
    ),
  );
}

class _WarmupCalculatorSheet extends StatefulWidget {
  final String exerciseName;
  final double initialWorkingWeightKg;

  const _WarmupCalculatorSheet({
    required this.exerciseName,
    required this.initialWorkingWeightKg,
  });

  @override
  State<_WarmupCalculatorSheet> createState() =>
      _WarmupCalculatorSheetState();
}

class _WarmupCalculatorSheetState extends State<_WarmupCalculatorSheet> {
  late final TextEditingController _weightCtrl;
  double _roundTo = 2.5;

  @override
  void initState() {
    super.initState();
    final initW = widget.initialWorkingWeightKg > 0
        ? widget.initialWorkingWeightKg
        : 60.0;
    _weightCtrl = TextEditingController(text: _fmt(initW));
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    super.dispose();
  }

  String _fmt(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  double _roundWeight(double raw) {
    if (_roundTo <= 0) return raw;
    return (raw / _roundTo).round() * _roundTo;
  }

  double get _workingWeight {
    final parsed = double.tryParse(_weightCtrl.text.replaceAll(',', '.'));
    return (parsed != null && parsed > 0) ? parsed : 0;
  }

  List<WarmupSetPlan> get _plan {
    final w = _workingWeight;
    if (w <= 0) return [];
    return [
      WarmupSetPlan(
        percent: 50,
        weightKg: _roundWeight(w * 0.50),
        reps: 10,
        note: 'Ringan & terkontrol',
      ),
      WarmupSetPlan(
        percent: 70,
        weightKg: _roundWeight(w * 0.70),
        reps: 5,
        note: 'Adaptasi tempo',
      ),
      WarmupSetPlan(
        percent: 85,
        weightKg: _roundWeight(w * 0.85),
        reps: 3,
        note: 'Aktivasi sebelum working set',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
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
          Text(
            'Warm-Up Sets: ${widget.exerciseName}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Hitung ramp-up sets otomatis (50% / 70% / 85%) dari working weight.',
            style: TextStyle(fontSize: 12, color: Colors.white60),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _weightCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Target Working Weight (kg)',
              suffixText: 'kg',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Pembulatan Beban (kg):',
            style: TextStyle(fontSize: 12, color: Colors.white60),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [0.5, 1.0, 1.25, 2.5, 5.0].map((step) {
              return ChoiceChip(
                label: Text(_fmt(step)),
                selected: _roundTo == step,
                onSelected: (_) => setState(() => _roundTo = step),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          if (plan.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Masukkan working weight lebih dari 0 kg.',
                  style: TextStyle(color: Colors.white54),
                ),
              ),
            )
          else
            ...plan.map((p) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.accentCyan.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${p.percent.toInt()}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.accentCyan,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_fmt(p.weightKg)} kg × ${p.reps} reps',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            p.note,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: plan.isEmpty
                  ? null
                  : () => Navigator.pop(context, plan),
              icon: const Icon(Icons.local_fire_department_rounded),
              label: const Text('Tambahkan 3 Set Warm-Up'),
            ),
          ),
        ],
      ),
    );
  }
}