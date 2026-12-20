import 'package:flutter/material.dart';
import '../data/exercise_catalog.dart';
import '../theme/app_theme.dart';

Future<CatalogExercise?> showExerciseCatalogSheet(BuildContext context) {
  return showModalBottomSheet<CatalogExercise>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _ExerciseCatalogSheet(),
  );
}

class _ExerciseCatalogSheet extends StatefulWidget {
  const _ExerciseCatalogSheet();

  @override
  State<_ExerciseCatalogSheet> createState() =>
      _ExerciseCatalogSheetState();
}

class _ExerciseCatalogSheetState extends State<_ExerciseCatalogSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<CatalogExercise> _allExercises = ExerciseCatalog.builtIn;
  String _selectedMuscle = 'All';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final loaded = await ExerciseCatalog.loadAll();
    if (mounted) {
      setState(() => _allExercises = loaded);
    }
  }

  List<CatalogExercise> get _filtered {
    return _allExercises.where((e) {
      final matchMuscle =
          _selectedMuscle == 'All' || e.muscleGroup == _selectedMuscle;
      final matchQuery =
          _query.isEmpty || e.name.toLowerCase().contains(_query.toLowerCase());
      return matchMuscle && matchQuery;
    }).toList();
  }

  Future<void> _showAddCustomDialog() async {
    final nameCtrl = TextEditingController(text: _query);
    String group = _selectedMuscle == 'All' ? 'Chest' : _selectedMuscle;

    final result = await showDialog<CatalogExercise>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Text('Tambah Gerakan Kustom'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Gerakan',
                  hintText: 'Contoh: Smith Machine Row',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: group,
                dropdownColor: AppTheme.surface,
                decoration: const InputDecoration(labelText: 'Kelompok Otot'),
                items: ExerciseCatalog.muscleGroups
                    .where((g) => g != 'All')
                    .map(
                      (g) => DropdownMenuItem(value: g, child: Text(g)),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => group = val);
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
              onPressed: () {
                final trimmed = nameCtrl.text.trim();
                if (trimmed.isNotEmpty) {
                  Navigator.pop(
                    ctx,
                    CatalogExercise(
                      name: trimmed,
                      muscleGroup: group,
                      isCustom: true,
                    ),
                  );
                }
              },
              child: const Text('Simpan & Pilih'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      await ExerciseCatalog.addCustom(result.name, result.muscleGroup);
      if (mounted) Navigator.pop(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    final height = MediaQuery.of(context).size.height * 0.82;

    return SizedBox(
      height: height,
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Katalog Gerakan',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton.icon(
                  onPressed: _showAddCustomDialog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Kustom'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari gerakan (misal: Bench, Squat)...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: ExerciseCatalog.muscleGroups.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final g = ExerciseCatalog.muscleGroups[idx];
                final selected = _selectedMuscle == g;
                return ChoiceChip(
                  label: Text(g),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedMuscle = g),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: Colors.white12),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Gerakan tidak ditemukan',
                          style: TextStyle(color: Colors.white60),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: _showAddCustomDialog,
                          icon: const Icon(Icons.add_rounded),
                          label: Text(
                            _query.isEmpty
                                ? 'Tambah Gerakan Kustom'
                                : 'Tambah "$_query"',
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (_, idx) {
                      final ex = items[idx];
                      return ListTile(
                        title: Text(
                          ex.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          ex.isCustom
                              ? '${ex.muscleGroup} • Kustom'
                              : ex.muscleGroup,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(
                          Icons.add_circle_outline_rounded,
                          color: AppTheme.accentCyan,
                        ),
                        onTap: () => Navigator.pop(context, ex),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}