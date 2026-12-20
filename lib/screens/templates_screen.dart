import '../widgets/exercise_catalog_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/workout_template_model.dart';
import '../providers/active_session_provider.dart';
import '../providers/equipment_provider.dart';
import '../providers/template_provider.dart';
import '../theme/app_theme.dart';

class TemplatesScreen extends ConsumerWidget {
  final VoidCallback? onStartWorkoutNavigate;

  const TemplatesScreen({super.key, this.onStartWorkoutNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templatesAsync = ref.watch(templateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout Templates'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.accentCyan,
        foregroundColor: Colors.black,
        onPressed: () => _openTemplateEditor(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Template Baru',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: templatesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error memuat template: $e')),
        data: (templates) {
          if (templates.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.list_alt_rounded,
                        size: 56, color: Colors.white24),
                    SizedBox(height: 12),
                    Text(
                      'Belum ada Workout Template',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Tap tombol "+ Template Baru" di bawah untuk membuat jadwal latihan Anda.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: templates.length,
            itemBuilder: (context, idx) {
              final tpl = templates[idx];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tpl.name,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit Template',
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () => _openTemplateEditor(
                              context,
                              ref,
                              existing: tpl,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus Template',
                            icon: const Icon(Icons.delete_outline,
                                size: 20, color: AppTheme.accentCoral),
                            onPressed: () =>
                                _confirmDeleteTemplate(context, ref, tpl),
                          ),
                        ],
                      ),
                      if (tpl.description != null &&
                          tpl.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          tpl.description!,
                          style: const TextStyle(
                              fontSize: 13, color: Colors.white60),
                        ),
                      ],
                      const SizedBox(height: 10),
                      ...tpl.exercises.map((ex) {
                        final hasSuperset = ex.supersetGroup != null &&
                            ex.supersetGroup!.isNotEmpty;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 5),
                          padding: hasSuperset
                              ? const EdgeInsets.only(left: 8)
                              : EdgeInsets.zero,
                          decoration: hasSuperset
                              ? const BoxDecoration(
                                  border: Border(
                                    left: BorderSide(
                                      color: AppTheme.accentAmber,
                                      width: 2.5,
                                    ),
                                  ),
                                )
                              : null,
                          child: Row(
                            children: [
                              if (hasSuperset)
                                Container(
                                  margin: const EdgeInsets.only(right: 6),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.accentAmber
                                        .withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    ex.supersetGroup!,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.accentAmber,
                                    ),
                                  ),
                                ),
                              Expanded(
                                child: Text(
                                  '${ex.exerciseName} (${ex.targetSets} set x ${ex.targetRepRange})',
                                  style: const TextStyle(
                                      fontSize: 13, color: Colors.white70),
                                ),
                              ),
                              if (ex.isUnilateral)
                                const Text(
                                  'x2',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.accentCyan,
                                  ),
                                ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () async {
                            HapticFeedback.mediumImpact();
                            await ref
                                .read(activeSessionProvider.notifier)
                                .startFromTemplate(tpl);
                            onStartWorkoutNavigate?.call();
                          },
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Quick Start Rutin Ini'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteTemplate(
    BuildContext context,
    WidgetRef ref,
    WorkoutTemplate tpl,
  ) async {
    if (tpl.id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Hapus Template?'),
        content: Text(
            'Template "${tpl.name}" akan dihapus. Riwayat latihan sebelumnya tetap aman.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus',
                style: TextStyle(color: AppTheme.accentCoral)),
          ),
        ],
      ),
    );

    if (ok == true) {
      HapticFeedback.mediumImpact();
      await ref.read(templateProvider.notifier).deleteTemplate(tpl.id!);
    }
  }

  Future<void> _openTemplateEditor(
    BuildContext context,
    WidgetRef ref, {
    WorkoutTemplate? existing,
  }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      builder: (_) => _TemplateEditorSheet(existing: existing),
    );
  }
}

class _TemplateEditorSheet extends ConsumerStatefulWidget {
  final WorkoutTemplate? existing;

  const _TemplateEditorSheet({this.existing});

  @override
  ConsumerState<_TemplateEditorSheet> createState() =>
      _TemplateEditorSheetState();
}

class _TemplateEditorSheetState
    extends ConsumerState<_TemplateEditorSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;
  late List<TemplateExercise> _exercises;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _descCtrl =
        TextEditingController(text: widget.existing?.description ?? '');
    _exercises = List<TemplateExercise>.from(
        widget.existing?.exercises ?? []);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _moveExercise(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _exercises.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      final item = _exercises.removeAt(index);
      _exercises.insert(target, item);
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollCtrl) {
        return Padding(
          padding: EdgeInsets.only(
            left: 18,
            right: 18,
            top: 14,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.existing == null
                        ? 'Buat Workout Template'
                        : 'Edit Workout Template',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  FilledButton(
                    onPressed: _saveTemplate,
                    child: const Text('Simpan'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Template (misal: Upper Body A)',
                        filled: true,
                        fillColor: AppTheme.surfaceElevated,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _descCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi Singkat (opsional)',
                        filled: true,
                        fillColor: AppTheme.surfaceElevated,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'DAFTAR GERAKAN (${_exercises.length})',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Colors.white60,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _openExerciseDialog(),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Tambah Gerakan'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (_exercises.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Belum ada gerakan. Tekan "+ Tambah Gerakan" untuk mengisi template.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white54),
                        ),
                      ),
                    ..._exercises.asMap().entries.map((entry) {
                      final i = entry.key;
                      final ex = entry.value;
                      return Card(
                        color: AppTheme.surfaceElevated,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(
                            ex.exerciseName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${ex.muscleGroup} \u2022 ${ex.targetSets} set (${ex.targetRepRange}) \u2022 Rest ${ex.restSeconds}s'
                            '${ex.supersetGroup != null && ex.supersetGroup!.isNotEmpty ? " \u2022 [${ex.supersetGroup}]" : ""}'
                            '${ex.isUnilateral ? " \u2022 Unilateral x2" : ""}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Geser Atas',
                                icon: const Icon(Icons.keyboard_arrow_up,
                                    size: 20),
                                onPressed:
                                    i > 0 ? () => _moveExercise(i, -1) : null,
                              ),
                              IconButton(
                                tooltip: 'Geser Bawah',
                                icon: const Icon(Icons.keyboard_arrow_down,
                                    size: 20),
                                onPressed: i < _exercises.length - 1
                                    ? () => _moveExercise(i, 1)
                                    : null,
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 19),
                                onPressed: () => _openExerciseDialog(
                                  editIndex: i,
                                  existingEx: ex,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    size: 19, color: AppTheme.accentCoral),
                                onPressed: () {
                                  setState(() => _exercises.removeAt(i));
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openExerciseDialog({
    int? editIndex,
    TemplateExercise? existingEx,
  }) async {
    final nameCtrl =
        TextEditingController(text: existingEx?.exerciseName ?? '');
    final setsCtrl =
        TextEditingController(text: (existingEx?.targetSets ?? 3).toString());
    final repsCtrl =
        TextEditingController(text: existingEx?.targetRepRange ?? '8-12');
    final restCtrl =
        TextEditingController(text: (existingEx?.restSeconds ?? 90).toString());
    final supersetCtrl =
        TextEditingController(text: existingEx?.supersetGroup ?? '');
    final noteCtrl =
        TextEditingController(text: existingEx?.pinnedNote ?? '');

    String muscle = existingEx?.muscleGroup ?? 'Chest';
    bool isUnilateral = existingEx?.isUnilateral ?? false;
    final eqList = ref.read(equipmentProvider).value?.equipmentList ?? [];
    int? selectedEqId = existingEx?.defaultEquipmentId ??
        (eqList.isNotEmpty ? eqList.first.id : null);

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: Text(existingEx == null ? 'Tambah Gerakan' : 'Edit Gerakan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.menu_book_rounded, size: 18),
                    label: const Text('Pilih dari Katalog Gerakan'),
                    onPressed: () async {
                      final picked = await showExerciseCatalogSheet(ctx);
                      if (picked != null) {
                        setDialogState(() {
                          nameCtrl.text = picked.name;
                          muscle = picked.muscleGroup;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Gerakan'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  key: ValueKey(muscle),
                  initialValue: muscle,
                  decoration:
                      const InputDecoration(labelText: 'Kelompok Otot'),
                  items: const [
                    'Chest',
                    'Back',
                    'Legs',
                    'Shoulders',
                    'Arms',
                    'Core'
                  ]
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => muscle = v);
                  },
                ),
                if (eqList.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    initialValue: selectedEqId,
                    decoration:
                        const InputDecoration(labelText: 'Bar / Mesin Default'),
                    items: eqList
                        .map((e) =>
                            DropdownMenuItem(value: e.id, child: Text(e.name)))
                        .toList(),
                    onChanged: (v) => setDialogState(() => selectedEqId = v),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: setsCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Target Set'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: repsCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Target Reps'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: restCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Rest (detik)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: supersetCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Superset (SS1)',
                          hintText: 'Opsional',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Pinned Note Mesin (opsional)',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Unilateral (x2 Volume)',
                      style: TextStyle(fontSize: 14)),
                  value: isUnilateral,
                  onChanged: (v) => setDialogState(() => isUnilateral = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                final newEx = TemplateExercise(
                  templateId: widget.existing?.id ?? 0,
                  exerciseName: nameCtrl.text.trim(),
                  muscleGroup: muscle,
                  defaultEquipmentId: selectedEqId,
                  targetSets: int.tryParse(setsCtrl.text) ?? 3,
                  targetRepRange: repsCtrl.text.trim().isEmpty
                      ? '8-12'
                      : repsCtrl.text.trim(),
                  restSeconds: int.tryParse(restCtrl.text) ?? 90,
                  isUnilateral: isUnilateral,
                  supersetGroup: supersetCtrl.text.trim().isEmpty
                      ? null
                      : supersetCtrl.text.trim().toUpperCase(),
                  pinnedNote: noteCtrl.text.trim().isEmpty
                      ? null
                      : noteCtrl.text.trim(),
                  sortOrder: editIndex ?? _exercises.length,
                );

                setState(() {
                  if (editIndex != null) {
                    _exercises[editIndex] = newEx;
                  } else {
                    _exercises.add(newEx);
                  }
                });
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveTemplate() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama template tidak boleh kosong.')),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    final template = WorkoutTemplate(
      id: widget.existing?.id,
      name: name,
      description:
          _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      sortOrder: widget.existing?.sortOrder ?? 0,
      exercises: _exercises,
    );

    await ref.read(templateProvider.notifier).saveTemplate(template);
    if (mounted) Navigator.pop(context);
  }
}