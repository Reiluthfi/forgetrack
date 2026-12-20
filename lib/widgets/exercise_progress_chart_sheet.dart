import '../database/database_helper.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class StrengthDataPoint {
  final DateTime date;
  final double maxWeightKg;
  final double estimated1RM;
  final int bestReps;

  const StrengthDataPoint({
    required this.date,
    required this.maxWeightKg,
    required this.estimated1RM,
    required this.bestReps,
  });

  /// Rumus Epley untuk estimasi 1RM
  static double calculateEpley1RM(double weightKg, int reps) {
    if (reps <= 1) return weightKg;
    return weightKg * (1 + (reps / 30.0));
  }
}

Future<void> showExerciseProgressChartSheet({
  required BuildContext context,
  required String exerciseName,
  required List<StrengthDataPoint> points,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ExerciseProgressChartSheet(
      exerciseName: exerciseName,
      points: points,
    ),
  );
}

class _ExerciseProgressChartSheet extends StatefulWidget {
  final String exerciseName;
  final List<StrengthDataPoint> points;

  const _ExerciseProgressChartSheet({
    required this.exerciseName,
    required this.points,
  });

  @override
  State<_ExerciseProgressChartSheet> createState() =>
      _ExerciseProgressChartSheetState();
}

class _ExerciseProgressChartSheetState
    extends State<_ExerciseProgressChartSheet> {
  bool _show1RM = false; // false = Max Weight, true = Estimasi 1RM

  String _fmt(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final sorted = [...widget.points]..sort((a, b) => a.date.compareTo(b.date));
    final hasData = sorted.isNotEmpty;

    double bestVal = 0;
    double latestVal = 0;
    double minY = 0;
    double maxY = 10;

    if (hasData) {
      final values =
          sorted.map((p) => _show1RM ? p.estimated1RM : p.maxWeightKg).toList();
      bestVal = values.reduce((a, b) => a > b ? a : b);
      latestVal = values.last;
      final minRaw = values.reduce((a, b) => a < b ? a : b);
      minY = (minRaw - 5).clamp(0, double.infinity);
      maxY = bestVal + 5;
      if ((maxY - minY) < 10) maxY = minY + 10;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
            widget.exerciseName,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tren progres beban & estimasi 1RM (Rumus Epley)',
            style: TextStyle(fontSize: 12, color: Colors.white60),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Max Weight')),
                    ButtonSegment(value: true, label: Text('Estimasi 1RM')),
                  ],
                  selected: {_show1RM},
                  onSelectionChanged: (s) =>
                      setState(() => _show1RM = s.first),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!hasData)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Belum ada riwayat set selesai untuk gerakan ini.',
                  style: TextStyle(color: Colors.white60),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else ...[
            Row(
              children: [
                _StatBadge(
                  label: _show1RM ? 'Rekor 1RM' : 'Rekor Beban',
                  value: '${_fmt(bestVal)} kg',
                ),
                const SizedBox(width: 12),
                _StatBadge(
                  label: 'Sesi Terakhir',
                  value: '${_fmt(latestVal)} kg',
                ),
                const SizedBox(width: 12),
                _StatBadge(
                  label: 'Total Sesi',
                  value: '${sorted.length}x',
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 220,
              child: LineChart(
                LineChartData(
                  minY: minY,
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: Colors.white12,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                        getTitlesWidget: (val, _) => Text(
                          _fmt(val),
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white54,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: sorted.length > 4
                            ? (sorted.length / 4).ceilToDouble()
                            : 1,
                        getTitlesWidget: (val, _) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= sorted.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              DateFormat('dd/MM').format(sorted[idx].date),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.white54,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) => spots.map((s) {
                        final p = sorted[s.x.toInt()];
                        final dateStr = DateFormat('dd MMM yy').format(p.date);
                        return LineTooltipItem(
                          '$dateStr\n${_fmt(s.y)} kg',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: AppTheme.accentCyan,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.accentCyan.withValues(alpha: 0.14),
                      ),
                      spots: List.generate(sorted.length, (i) {
                        final p = sorted[i];
                        return FlSpot(
                          i.toDouble(),
                          _show1RM ? p.estimated1RM : p.maxWeightKg,
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final String label;
  final String value;

  const _StatBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Colors.white54),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppTheme.accentCyan,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
/// Mengambil riwayat sesi selesai dari SQLite lalu menampilkan grafik progres gerakan.
Future<void> openExerciseProgressChartFromDb(
  BuildContext context,
  String exerciseName,
) async {
  final sessions = await DatabaseHelper.instance.getCompletedSessions();
  final target = exerciseName.trim().toLowerCase();
  final List<StrengthDataPoint> points = [];

  for (final s in sessions) {
    double maxW = 0;
    double best1RM = 0;
    int bestReps = 0;
    bool found = false;

    for (final ex in s.exercises) {
      if (ex.exerciseName.trim().toLowerCase() != target) continue;
      for (final st in ex.sets) {
        if (!st.isCompleted || st.weightKg <= 0) continue;
        found = true;
        final est = StrengthDataPoint.calculateEpley1RM(st.weightKg, st.reps);
        if (st.weightKg > maxW) {
          maxW = st.weightKg;
          bestReps = st.reps;
        }
        if (est > best1RM) {
          best1RM = est;
        }
      }
    }

    if (found) {
      points.add(
        StrengthDataPoint(
          date: s.startedAt,
          maxWeightKg: maxW,
          estimated1RM: best1RM,
          bestReps: bestReps,
        ),
      );
    }
  }

  if (!context.mounted) return;
  await showExerciseProgressChartSheet(
    context: context,
    exerciseName: exerciseName,
    points: points,
  );
}