import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/weight_step_provider.dart';
import '../theme/app_theme.dart';

Future<double?> showCustomWeightPickerSheet({
  required BuildContext context,
  required double initialWeightKg,
  String title = 'Atur Berat Beban (kg)',
}) {
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _CustomWeightPickerSheet(
      initialWeightKg: initialWeightKg,
      title: title,
    ),
  );
}

class _CustomWeightPickerSheet extends ConsumerStatefulWidget {
  final double initialWeightKg;
  final String title;

  const _CustomWeightPickerSheet({
    required this.initialWeightKg,
    required this.title,
  });

  @override
  ConsumerState<_CustomWeightPickerSheet> createState() =>
      _CustomWeightPickerSheetState();
}

class _CustomWeightPickerSheetState
    extends ConsumerState<_CustomWeightPickerSheet> {
  late TextEditingController _weightCtrl;
  final List<double> _stepPresets = const [0.5, 1.0, 1.25, 2.0, 2.5, 5.0];

  @override
  void initState() {
    super.initState();
    _weightCtrl = TextEditingController(
      text: widget.initialWeightKg % 1 == 0
          ? widget.initialWeightKg.toInt().toString()
          : widget.initialWeightKg.toString(),
    );
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    super.dispose();
  }

  double get _currentWeight {
    final parsed = double.tryParse(_weightCtrl.text.replaceAll(',', '.'));
    return parsed != null && parsed >= 0 ? parsed : 0.0;
  }

  void _adjust(double delta) {
    final next = (_currentWeight + delta).clamp(0.0, 1000.0);
    _weightCtrl.text = next % 1 == 0
        ? next.toInt().toString()
        : double.parse(next.toStringAsFixed(2)).toString();
    HapticFeedback.selectionClick();
    setState(() {});
  }

  Future<void> _promptCustomStep(double currentStep) async {
    final ctrl = TextEditingController(text: currentStep.toString());
    final res = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Step Kustom (kg)'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            hintText: 'Contoh: 0.75 atau 1.5',
            suffixText: 'kg',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (res != null && res > 0) {
      await ref.read(weightStepProvider.notifier).setStep(res);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = ref.watch(weightStepProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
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
          const SizedBox(height: 14),
          Text(
            widget.title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: () => _adjust(-step),
                icon: const Icon(Icons.remove_rounded),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _weightCtrl,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.accentCyan,
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,2}')),
                  ],
                  decoration: const InputDecoration(
                    suffixText: 'kg',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                onPressed: () => _adjust(step),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Kenaikan / Step Tombol (- / +)',
            style: TextStyle(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ..._stepPresets.map((p) {
                final selected = (step - p).abs() < 0.001;
                return ChoiceChip(
                  label: Text('${p % 1 == 0 ? p.toInt() : p} kg'),
                  selected: selected,
                  onSelected: (_) =>
                      ref.read(weightStepProvider.notifier).setStep(p),
                );
              }),
              ActionChip(
                avatar: const Icon(Icons.edit_rounded, size: 15),
                label: Text(
                  _stepPresets.any((p) => (step - p).abs() < 0.001)
                      ? 'Custom...'
                      : 'Custom ($step kg)',
                ),
                onPressed: () => _promptCustomStep(step),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.pop(context, _currentWeight),
              icon: const Icon(Icons.check_rounded),
              label: const Text('Pakai Berat Ini'),
            ),
          ),
        ],
      ),
    );
  }
}