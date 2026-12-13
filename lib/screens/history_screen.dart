import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/workout_session_model.dart';
import '../providers/history_provider.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  String _formatDayHeader(DateTime dt) {
    const hari = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu'
    ];
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    final dayName = hari[dt.weekday - 1];
    final monthName = bulan[dt.month - 1];
    return '$dayName, ${dt.day} $monthName ${dt.year}';
  }

  String _formatDuration(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    if (mins < 60) return '${mins}m';
    final h = mins ~/ 60;
    final m = mins % 60;
    return '${h}j ${m}m';
  }

  String _fmtNum(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(historyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout History'),
      ),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error memuat riwayat: $e')),
        data: (sessions) {
          if (sessions.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.history_rounded,
                        size: 56, color: Colors.white24),
                    SizedBox(height: 12),
                    Text(
                      'Belum Ada Riwayat Latihan',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Selesaikan sesi latihan pertama Anda di tab Workout untuk melihat log harian di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  ],
                ),
              ),
            );
          }

          // Kelompokkan sesi berdasarkan tanggal (YYYY-MM-DD)
          final Map<String, List<WorkoutSession>> groupedByDay = {};
          for (final s in sessions) {
            final dt = s.completedAt ?? s.startedAt;
            final key = DateFormat('yyyy-MM-dd').format(dt);
            groupedByDay.putIfAbsent(key, () => []).add(s);
          }

          final dayKeys = groupedByDay.keys.toList();

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            itemCount: dayKeys.length,
            itemBuilder: (context, idx) {
              final dayKey = dayKeys[idx];
              final daySessions = groupedByDay[dayKey]!;
              final sampleDate =
                  daySessions.first.completedAt ?? daySessions.first.startedAt;
              final dailyTotalVolume = daySessions.fold<double>(
                  0.0, (sum, s) => sum + s.totalVolumeKg);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Hari & Tanggal
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded,
                                size: 15, color: AppTheme.accentCyan),
                            const SizedBox(width: 8),
                            Text(
                              _formatDayHeader(sampleDate),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.accentCyan,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${daySessions.length} sesi \u2022 ${_fmtNum(dailyTotalVolume)} kg',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white60,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Kartu Sesi dalam Hari Tersebut
                  ...daySessions.map((session) {
                    final timeStr = DateFormat('HH:mm')
                        .format(session.completedAt ?? session.startedAt);
                    final prCount = session.exercises.fold<int>(
                      0,
                      (sum, ex) =>
                          sum + ex.sets.where((st) => st.isPr).length,
                    );

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () =>
                            _showSessionDetailSheet(context, ref, session),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      session.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (prCount > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppTheme.accentAmber
                                            .withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '$prCount PR',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          color: AppTheme.accentAmber,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Pukul $timeStr \u2022 Durasi ${_formatDuration(session.durationSeconds)} \u2022 Tonase ${_fmtNum(session.totalVolumeKg)} kg',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white60,
                                ),
                              ),
                              const Divider(height: 18, color: Colors.white12),
                              // Ringkasan gerakan apa saja yang dilakukan pada hari tersebut
                              ...session.exercises.map((ex) {
                                final doneSets = ex.sets
                                    .where((st) => st.isCompleted)
                                    .toList();
                                final bestSet = doneSets.isEmpty
                                    ? null
                                    : doneSets.reduce((a, b) =>
                                        a.weightKg >= b.weightKg ? a : b);

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${doneSets.length}x ${ex.exerciseName}',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: Colors.white70),
                                        ),
                                      ),
                                      if (bestSet != null)
                                        Text(
                                          'Top: ${_fmtNum(bestSet.weightKg)} kg x ${bestSet.reps}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.accentGreen,
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              }),
                              const SizedBox(height: 6),
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    'Tap untuk rincian set',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.accentCyan,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Icon(Icons.chevron_right_rounded,
                                      size: 16, color: AppTheme.accentCyan),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showSessionDetailSheet(
    BuildContext context,
    WidgetRef ref,
    WorkoutSession session,
  ) async {
    final dt = session.completedAt ?? session.startedAt;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(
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
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.name,
                          style: const TextStyle(
                              fontSize: 19, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_formatDayHeader(dt)} \u2022 Pukul ${DateFormat('HH:mm').format(dt)}',
                          style: const TextStyle(
                              fontSize: 13, color: AppTheme.accentCyan),
                        ),
                      ],
                    ),
                  ),
                  if (session.id != null)
                    IconButton(
                      tooltip: 'Hapus Log Sesi Ini',
                      icon: const Icon(Icons.delete_outline,
                          color: AppTheme.accentCoral),
                      onPressed: () async {
                        HapticFeedback.mediumImpact();
                        await ref
                            .read(historyProvider.notifier)
                            .deleteSession(session.id!);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text(
                      'Durasi: ${_formatDuration(session.durationSeconds)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Volume: ${_fmtNum(session.totalVolumeKg)} kg',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.accentGreen,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView.builder(
                  controller: scrollCtrl,
                  itemCount: session.exercises.length,
                  itemBuilder: (_, idx) {
                    final ex = session.exercises[idx];
                    return Card(
                      color: AppTheme.surfaceElevated,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    ex.exerciseName,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  ex.muscleGroup,
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.white54),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ...ex.sets.asMap().entries.map((sEntry) {
                              final sNum = sEntry.key + 1;
                              final st = sEntry.value;
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 55,
                                      child: Text(
                                        'Set $sNum',
                                        style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.white60),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        '${_fmtNum(st.weightKg)} kg x ${st.reps} reps'
                                        '${ex.isUnilateral ? " (x2 sisi)" : ""}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: st.isCompleted
                                              ? Colors.white
                                              : Colors.white38,
                                        ),
                                      ),
                                    ),
                                    if (st.estimated1Rm > 0)
                                      Text(
                                        '1RM ~${_fmtNum(st.estimated1Rm)}kg',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.white54),
                                      ),
                                    if (st.isPr) ...[
                                      const SizedBox(width: 6),
                                      const Text(
                                        'PR',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          color: AppTheme.accentAmber,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
