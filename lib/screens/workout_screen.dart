import '../widgets/warmup_calculator_sheet.dart';
import '../widgets/exercise_progress_chart_sheet.dart';
import '../widgets/exercise_catalog_sheet.dart';
import '../providers/weight_step_provider.dart';
import '../widgets/custom_weight_picker_sheet.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/workout_session_model.dart';
import '../providers/active_session_provider.dart';
import '../providers/equipment_provider.dart';
import '../providers/history_provider.dart';
import '../providers/rest_timer_provider.dart';
import '../providers/target_provider.dart';
import '../providers/template_provider.dart';
import '../services/wakelock_service.dart';
import '../theme/app_theme.dart';

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  Timer? _sessionClock;
  int _elapsedSeconds = 0;
  bool _isTimerRunning = false;
  int? _lastSessionId;

  @override
  void initState() {
    super.initState();
    _sessionClock = Timer.periodic(const Duration(seconds: 1), (_) {
      final session = ref.read(activeSessionProvider).value?.session;
      if (session != null && mounted) {
        if (_lastSessionId != session.id) {
          _lastSessionId = session.id;
          _elapsedSeconds = 0;
          _isTimerRunning = false;
        }
        if (_isTimerRunning) {
          setState(() {
            _elapsedSeconds++;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _sessionClock?.cancel();
    super.dispose();
  }

  String _formatDuration(int totalSec) {
    final h = (totalSec ~/ 3600).toString().padLeft(2, '0');
    final m = ((totalSec % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String _fmtNum(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final activeAsync = ref.watch(activeSessionProvider);
    final restState = ref.watch(restTimerProvider);

    return activeAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text('Error memuat sesi: $e')),
      ),
      data: (activeState) {
        final session = activeState.session;

        // Jika belum ada sesi aktif: Tampilkan Quick Start & Pilihan Template
        if (session == null) {
          return _buildIdleStartScreen(context);
        }

        if (_lastSessionId != session.id) {
          _lastSessionId = session.id;
          _elapsedSeconds = 0;
          _isTimerRunning = false;
        }
        final displaySec = _elapsedSeconds;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              session.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: _isTimerRunning ? 'Jeda Timer Workout' : 'Mulai Timer Workout',
                icon: Icon(
                  _isTimerRunning
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_fill_rounded,
                  color: _isTimerRunning
                      ? AppTheme.accentAmber
                      : AppTheme.accentGreen,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _isTimerRunning = !_isTimerRunning;
                  });
                },
              ),
              IconButton(
                tooltip: 'Layar Tetap Menyala (WakeLock)',
                icon: Icon(
                  WakelockService.isEnabled
                      ? Icons.light_mode_rounded
                      : Icons.bedtime_outlined,
                  color: WakelockService.isEnabled
                      ? AppTheme.accentAmber
                      : Colors.white54,
                ),
                onPressed: () async {
                  HapticFeedback.selectionClick();
                  await WakelockService.toggle();
                  setState(() {});
                },
              ),
              TextButton(
                onPressed: () => _confirmFinishWorkout(context, displaySec),
                child: const Text(
                  'SELESAI',
                  style: TextStyle(
                    color: AppTheme.accentGreen,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              // Pinned Live Session Header
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  border: Border(
                    bottom: BorderSide(
                        color: Colors.white.withValues(alpha: 0.08)),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _HeaderStat(
                      label: 'DURASI',
                      value: _formatDuration(displaySec),
                      color: AppTheme.accentCyan,
                    ),
                    _HeaderStat(
                      label: 'SET SELESAI',
                      value:
                          '${activeState.completedSetsCount} / ${activeState.totalSetsCount}',
                      color: Colors.white,
                    ),
                    _HeaderStat(
                      label: 'TOTAL VOLUME',
                      value: '${_fmtNum(activeState.liveTotalVolumeKg)} kg',
                      color: AppTheme.accentGreen,
                    ),
                  ],
                ),
              ),

              // Daftar Latihan & Set
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 120),
                  itemCount: session.exercises.length + 1,
                  itemBuilder: (context, idx) {
                    if (idx == session.exercises.length) {
                      return Column(
                        children: [
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => _showAddExerciseDialog(context),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Tambah Latihan ke Sesi Ini'),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () => _confirmDiscardWorkout(context),
                            child: const Text(
                              'Batalkan & Hapus Sesi',
                              style: TextStyle(color: AppTheme.accentCoral),
                            ),
                          ),
                        ],
                      );
                    }

                    final ex = session.exercises[idx];
                    final prevSets =
                        activeState.lastWorkoutCache[ex.exerciseName] ?? [];
                    return _buildExerciseCard(context, idx, ex, prevSets);
                  },
                ),
              ),

              // Docked Background Rest Timer Bar
              if (restState.isRunning) _buildRestTimerBar(restState),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIdleStartScreen(BuildContext context) {
    final templatesAsync = ref.watch(templateProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mulai Latihan')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.accentCyan,
        foregroundColor: Colors.black,
        onPressed: () {
          HapticFeedback.mediumImpact();
          ref.read(activeSessionProvider.notifier).startEmptyWorkout();
        },
        icon: const Icon(Icons.flash_on_rounded),
        label: const Text(
          'Quick Start Kosong',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: templatesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (templates) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              const Text(
                'PILIH DARI WORKOUT TEMPLATE',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: Colors.white60,
                ),
              ),
              const SizedBox(height: 12),
              ...templates.map((tpl) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tpl.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (tpl.description != null &&
                            tpl.description!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            tpl.description!,
                            style: const TextStyle(
                                fontSize: 13, color: Colors.white60),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: tpl.exercises.map((e) {
                            final label = e.supersetGroup != null
                                ? '[${e.supersetGroup}] ${e.exerciseName}'
                                : e.exerciseName;
                            return Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(label,
                                  style: const TextStyle(fontSize: 12)),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              ref
                                  .read(activeSessionProvider.notifier)
                                  .startFromTemplate(tpl);
                            },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Mulai Rutin Ini'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  Widget _buildExerciseCard(
    BuildContext context,
    int exIdx,
    SessionExercise ex,
    List<WorkoutSet> prevSets,
  ) {
    final notifier = ref.read(activeSessionProvider.notifier);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Latihan + Superset + Unilateral Toggle
            Row(
              children: [
                if (ex.supersetGroup != null &&
                    ex.supersetGroup!.isNotEmpty) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.accentAmber.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.accentAmber),
                    ),
                    child: Text(
                      ex.supersetGroup!,
                      style: const TextStyle(
                        color: AppTheme.accentAmber,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ex.exerciseName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${ex.muscleGroup} \u2022 Istirahat ${ex.restSeconds}s',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.white54),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Kalkulator Warm-Up',
                  icon: const Icon(
                    Icons.local_fire_department_rounded,
                    color: Colors.orangeAccent,
                  ),
                  onPressed: () async {
                    HapticFeedback.selectionClick();
                    final initialW = ex.sets.isNotEmpty
                        ? ex.sets
                            .map((s) => s.weightKg)
                            .reduce((a, b) => a > b ? a : b)
                        : 60.0;
                    final plan = await showWarmupCalculatorSheet(
                      context: context,
                      exerciseName: ex.exerciseName,
                      initialWorkingWeightKg: initialW,
                    );
                    if (plan == null || plan.isEmpty) return;
                    await notifier.addWarmupSets(
                      exIdx,
                      plan
                          .map((p) => (weightKg: p.weightKg, reps: p.reps))
                          .toList(),
                    );
                  },
                ),
                IconButton(
                  tooltip: 'Grafik Progres',
                  icon: const Icon(
                    Icons.show_chart_rounded,
                    color: AppTheme.accentCyan,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    openExerciseProgressChartFromDb(context, ex.exerciseName);
                  },
                ),
                FilterChip(
                  label: const Text('x2 Uni', style: TextStyle(fontSize: 12)),
                  selected: ex.isUnilateral,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    notifier.toggleUnilateral(exIdx);
                  },
                ),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'note') {
                      _editPinnedNoteDialog(context, exIdx, ex);
                    } else if (val == 'copy' && prevSets.isNotEmpty) {
                      HapticFeedback.mediumImpact();
                      notifier.copyLastWorkoutForExercise(exIdx);
                    } else if (val == 'delete') {
                      notifier.removeExercise(exIdx);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'note',
                      child: Text('Edit Pinned Machine Note'),
                    ),
                    if (prevSets.isNotEmpty)
                      const PopupMenuItem(
                        value: 'copy',
                        child: Text('Copy Last Workout Sets'),
                      ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Hapus Latihan',
                          style: TextStyle(color: AppTheme.accentCoral)),
                    ),
                  ],
                ),
              ],
            ),

            // Pinned Machine Setting Note Banner
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _editPinnedNoteDialog(context, exIdx, ex),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.push_pin_rounded,
                        size: 15, color: AppTheme.accentAmber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        (ex.pinnedNote != null && ex.pinnedNote!.isNotEmpty)
                            ? ex.pinnedNote!
                            : 'Tap untuk catat posisi kursi / pin mesin...',
                        style: TextStyle(
                          fontSize: 12,
                          color: (ex.pinnedNote != null &&
                                  ex.pinnedNote!.isNotEmpty)
                              ? Colors.white.withValues(alpha: 0.85)
                              : Colors.white38,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Tombol Copy Last jika ada riwayat sesi lalu
            if (prevSets.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppTheme.accentCyan,
                  ),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    notifier.copyLastWorkoutForExercise(exIdx);
                  },
                  icon: const Icon(Icons.history_rounded, size: 16),
                  label: const Text('Copy Last', style: TextStyle(fontSize: 12)),
                ),
              ),
            ],

            const SizedBox(height: 6),
            // Header Kolom Set
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                      width: 34,
                      child: Text('SET',
                          style:
                              TextStyle(fontSize: 11, color: Colors.white54))),
                  Expanded(
                      flex: 2,
                      child: Text('PREV',
                          style:
                              TextStyle(fontSize: 11, color: Colors.white54))),
                  Expanded(
                      flex: 3,
                      child: Center(
                          child: Text('BERAT (KG)',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.white54)))),
                  Expanded(
                      flex: 3,
                      child: Center(
                          child: Text('REPS',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.white54)))),
                  SizedBox(
                      width: 48,
                      child: Center(
                          child: Text('DONE',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.white54)))),
                ],
              ),
            ),

            // Baris Set
            ...ex.sets.asMap().entries.map((entry) {
              final sIdx = entry.key;
              final st = entry.value;
              final prev = sIdx < prevSets.length ? prevSets[sIdx] : null;

              return Dismissible(
                key: ValueKey('set_${exIdx}_${sIdx}_${st.id}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.accentCoral.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child:
                      const Icon(Icons.delete, color: AppTheme.accentCoral),
                ),
                onDismissed: (_) {
                  HapticFeedback.mediumImpact();
                  notifier.removeSet(exIdx, sIdx);
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  decoration: BoxDecoration(
                    color: st.isCompleted
                        ? AppTheme.accentGreen.withValues(alpha: 0.12)
                        : AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: st.isPr
                        ? Border.all(color: AppTheme.accentAmber, width: 1.5)
                        : null,
                  ),
                  child: Row(
                    children: [
                      // Set # + Tipe Set (W / Warm / Drop)
                      SizedBox(
                        width: 34,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            final nextType = st.setType == 'Working'
                                ? 'Warm-up'
                                : st.setType == 'Warm-up'
                                    ? 'Drop Set'
                                    : 'Working';
                            notifier.updateSetValues(exIdx, sIdx,
                                setType: nextType);
                          },
                          child: Column(
                            children: [
                              Text(
                                '${sIdx + 1}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900, fontSize: 14),
                              ),
                              if (st.setType != 'Working')
                                Text(
                                  st.setType == 'Warm-up' ? 'W' : 'D',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.accentAmber,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      // Previous Memory
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              prev != null
                                  ? '${_fmtNum(prev.weightKg)}x${prev.reps}'
                                  : '-',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.white60),
                            ),
                            if (st.isPr)
                              const Text(
                                'NEW PR!',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.accentAmber,
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Berat Stepper (- 0.25 / Nilai / + 0.25 + Kalkulator)
                      Expanded(
                        flex: 3,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _MiniStepBtn(
                              icon: Icons.remove,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                notifier.updateSetValues(
                                  exIdx,
                                  sIdx,
                                  weightKg:
                                      (st.weightKg - ref.read(weightStepProvider)).clamp(0.0, 999.0),
                                );
                              },
                            ),
                            InkWell(
                              onTap: () async {
                                final newWeight =
                                    await showCustomWeightPickerSheet(
                                  context: context,
                                  initialWeightKg: st.weightKg,
                                  title: ex.exerciseName,
                                );
                                if (newWeight != null) {
                                  notifier.updateSetValues(
                                    exIdx,
                                    sIdx,
                                    weightKg: newWeight,
                                  );
                                }
                              },
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(
                                  _fmtNum(st.weightKg),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                            _MiniStepBtn(
                              icon: Icons.add,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                notifier.updateSetValues(
                                  exIdx,
                                  sIdx,
                                  weightKg: st.weightKg + ref.read(weightStepProvider),
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      // Reps Stepper (-1 / Nilai / +1)
                      Expanded(
                        flex: 3,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _MiniStepBtn(
                              icon: Icons.remove,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                notifier.updateSetValues(
                                  exIdx,
                                  sIdx,
                                  reps: (st.reps - 1).clamp(1, 200),
                                );
                              },
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Text(
                                '${st.reps}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            _MiniStepBtn(
                              icon: Icons.add,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                notifier.updateSetValues(
                                  exIdx,
                                  sIdx,
                                  reps: st.reps + 1,
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      // Done Checkmark (>= 48dp tap target)
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: st.isCompleted
                                ? AppTheme.accentGreen
                                : Colors.white.withValues(alpha: 0.08),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: Icon(
                            Icons.check_rounded,
                            color: st.isCompleted ? Colors.black : Colors.white,
                          ),
                          onPressed: () async {
                            HapticFeedback.selectionClick();
                            final res = await notifier.toggleSetCompletion(
                                exIdx, sIdx);

                            if (res.isNewPr && context.mounted) {
                              HapticFeedback.heavyImpact();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: AppTheme.accentAmber,
                                  content: Text(
                                    'NEW PR! ${ex.exerciseName}: ${_fmtNum(st.weightKg)} kg x ${st.reps}',
                                    style: const TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              );
                            }

                            if (res.shouldStartRestTimer) {
                              ref.read(restTimerProvider.notifier).startTimer(
                                    seconds: ex.restSeconds,
                                    exerciseName: ex.exerciseName,
                                  );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

            // Tombol Tambah Set
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  notifier.addSet(exIdx);
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('+ Tambah Set'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRestTimerBar(RestTimerState restState) {
    final restNotifier = ref.read(restTimerProvider.notifier);
    final mins = (restState.remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (restState.remainingSeconds % 60).toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        border: Border(
          top: BorderSide(color: AppTheme.accentCyan.withValues(alpha: 0.4)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LinearProgressIndicator(
            value: restState.progress,
            backgroundColor: Colors.white12,
            color: AppTheme.accentCyan,
            minHeight: 4,
            borderRadius: BorderRadius.circular(2),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'REST TIMER',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.accentCyan,
                    ),
                  ),
                  Text(
                    '$mins:$secs',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              OutlinedButton(
                onPressed: () => restNotifier.adjustTime(-15),
                child: const Text('-15s'),
              ),
              const SizedBox(width: 6),
              OutlinedButton(
                onPressed: () => restNotifier.adjustTime(15),
                child: const Text('+15s'),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                onPressed: () => restNotifier.togglePause(),
                icon: Icon(
                  restState.isPaused
                      ? Icons.play_arrow_rounded
                      : Icons.pause_rounded,
                ),
              ),
              const SizedBox(width: 4),
              TextButton(
                onPressed: () => restNotifier.skipTimer(),
                child: const Text('Skip'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editPinnedNoteDialog(
    BuildContext context,
    int exIdx,
    SessionExercise ex,
  ) async {
    final ctrl = TextEditingController(text: ex.pinnedNote ?? '');
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('Pinned Note: ${ex.exerciseName}'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Misal: Kursi lubang #3, pin beban #4...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              await ref
                  .read(activeSessionProvider.notifier)
                  .updatePinnedNote(exIdx, ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddExerciseDialog(BuildContext context) async {
    final picked = await showExerciseCatalogSheet(context);
    if (picked == null) return;

    final eqList = ref.read(equipmentProvider).value?.equipmentList ?? [];
    final defaultEqId = eqList.isNotEmpty ? eqList.first.id : null;

    await ref.read(activeSessionProvider.notifier).addExerciseToSession(
          exerciseName: picked.name,
          muscleGroup: picked.muscleGroup,
          equipmentId: defaultEqId,
        );
  }

  Future<void> _confirmFinishWorkout(
      BuildContext context, int elapsedSeconds) async {
    final prCount =
        ref.read(activeSessionProvider).value?.newlyAchievedPrCount ?? 0;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Selesaikan Sesi Latihan?'),
        content: const Text(
          'Semua set yang dicentang akan disimpan ke riwayat dan target progres Anda akan diperbarui otomatis.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Lanjut Latihan'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Selesai & Simpan'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    ref.read(restTimerProvider.notifier).skipTimer();
    final saved = await ref
        .read(activeSessionProvider.notifier)
        .completeWorkout(elapsedSeconds);

    await ref.read(historyProvider.notifier).refresh();
    await ref.read(targetProvider.notifier).refresh();

    if (saved != null && context.mounted) {
      HapticFeedback.heavyImpact();
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Row(
            children: [
              Icon(Icons.emoji_events_rounded, color: AppTheme.accentAmber),
              SizedBox(width: 8),
              Text('Workout Selesai!'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Durasi: ${_formatDuration(saved.durationSeconds)}'),
              const SizedBox(height: 6),
              Text('Total Tonase: ${_fmtNum(saved.totalVolumeKg)} kg'),
              const SizedBox(height: 6),
              Text('Latihan Selesai: ${saved.exercises.length} gerakan'),
              const SizedBox(height: 6),
              Text(
                'Rekor PR Baru: $prCount PR',
                style: const TextStyle(
                  color: AppTheme.accentAmber,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Mantap!'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _confirmDiscardWorkout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Hapus Sesi Aktif?'),
        content: const Text('Catatan latihan sesi ini tidak akan disimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus Sesi',
                style: TextStyle(color: AppTheme.accentCoral)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      ref.read(restTimerProvider.notifier).skipTimer();
      await ref.read(activeSessionProvider.notifier).discardActiveWorkout();
    }
  }
}

class _HeaderStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _HeaderStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: Colors.white54,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _MiniStepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MiniStepBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 30,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16),
      ),
    );
  }
}

