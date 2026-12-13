import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/body_metric_model.dart';
import '../models/goal_target_model.dart';
import '../providers/body_metric_provider.dart';
import '../providers/history_provider.dart';
import '../providers/target_provider.dart';
import '../theme/app_theme.dart';

class TargetsBodyScreen extends ConsumerStatefulWidget {
  const TargetsBodyScreen({super.key});

  @override
  ConsumerState<TargetsBodyScreen> createState() =>
      _TargetsBodyScreenState();
}

class _TargetsBodyScreenState extends ConsumerState<TargetsBodyScreen> {
  int _selectedMetricChart = 0; // 0: Weight, 1: Waist/Navel, 2: Arm

  String _fmt(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  String _bmiCategory(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25.0) return 'Normal';
    if (bmi < 30.0) return 'Overweight';
    return 'Obese';
  }

  Color _bmiColor(double bmi) {
    if (bmi < 18.5) return AppTheme.accentCyan;
    if (bmi < 25.0) return AppTheme.accentGreen;
    if (bmi < 30.0) return AppTheme.accentAmber;
    return AppTheme.accentCoral;
  }

  @override
  Widget build(BuildContext context) {
    final targetsAsync = ref.watch(targetProvider);
    final weeklySetsAsync = ref.watch(weeklyMuscleSetsProvider);
    final bodyAsync = ref.watch(bodyMetricProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Targets & Body'),
        actions: [
          IconButton(
            tooltip: 'Atur Tinggi Badan (BMI)',
            icon: const Icon(Icons.height_rounded, color: AppTheme.accentCyan),
            onPressed: () => _showHeightDialog(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          // ===================================================================
          // BAGIAN 1: BIWEEKLY / MONTHLY TARGET PLACE
          // ===================================================================
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'BIWEEKLY & MONTHLY TARGETS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: Colors.white60,
                ),
              ),
              TextButton.icon(
                onPressed: () => _showAddTargetDialog(context),
                icon: const Icon(Icons.add_task_rounded, size: 18),
                label: const Text('Target Baru'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          targetsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error memuat target: $e'),
            data: (targets) {
              if (targets.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Belum ada target aktif. Buat target beban, frekuensi latihan, atau lingkar tubuh.',
                            style: TextStyle(color: Colors.white60, fontSize: 13),
                          ),
                        ),
                        FilledButton(
                          onPressed: () => _showAddTargetDialog(context),
                          child: const Text('Buat'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                children: targets.map((t) {
                  final daysLeft =
                      t.endDate.difference(DateTime.now()).inDays;
                  final pct = (t.progressRatio * 100).round();

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: t.cycleType == 'biweekly'
                                      ? AppTheme.accentAmber
                                          .withValues(alpha: 0.2)
                                      : AppTheme.accentCyan
                                          .withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  t.cycleType == 'biweekly'
                                      ? 'BIWEEKLY'
                                      : 'MONTHLY',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: t.cycleType == 'biweekly'
                                        ? AppTheme.accentAmber
                                        : AppTheme.accentCyan,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  t.title,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (t.isCompleted)
                                const Icon(Icons.check_circle_rounded,
                                    color: AppTheme.accentGreen, size: 20),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    size: 18, color: AppTheme.accentCoral),
                                onPressed: () {
                                  if (t.id != null) {
                                    HapticFeedback.mediumImpact();
                                    ref
                                        .read(targetProvider.notifier)
                                        .deleteTarget(t.id!);
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_fmt(t.currentValue)} / ${_fmt(t.targetValue)} ${t.unit}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                t.isCompleted
                                    ? 'Tercapai ($pct%)'
                                    : '${daysLeft >= 0 ? "$daysLeft hari lagi" : "Berakhir"} \u2022 $pct%',
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.white60),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: t.progressRatio,
                            minHeight: 7,
                            borderRadius: BorderRadius.circular(4),
                            backgroundColor: Colors.white12,
                            color: t.isCompleted
                                ? AppTheme.accentGreen
                                : AppTheme.accentCyan,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 22),

          // ===================================================================
          // BAGIAN 2: WEEKLY SETS PER MUSCLE GROUP (BAR CHART)
          // ===================================================================
          const Text(
            'VOLUME MINGGUAN PER OTOT (WORKING SETS)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: Colors.white60,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
              child: weeklySetsAsync.when(
                loading: () => const SizedBox(
                  height: 180,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text('Error memuat grafik otot: $e'),
                data: (muscleMap) {
                  const groups = [
                    'Chest',
                    'Back',
                    'Legs',
                    'Shoulders',
                    'Arms',
                    'Core'
                  ];
                  final maxSet = groups.map<int>((g) => (muscleMap[g] ?? 0)).fold<int>(20, (a, b) => a > b ? a : b);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '7 Hari Terakhir',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Zona Ideal: 10-20 sets/minggu',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.accentGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 185,
                        child: BarChart(
                          BarChartData(
                            maxY: (maxSet + 4).toDouble(),
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              horizontalInterval: 5,
                              getDrawingHorizontalLine: (val) => FlLine(
                                color: val == 10 || val == 20
                                    ? AppTheme.accentGreen
                                        .withValues(alpha: 0.35)
                                    : Colors.white10,
                                strokeWidth: 1,
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 26,
                                  interval: 5,
                                  getTitlesWidget: (v, _) => Text(
                                    v.toInt().toString(),
                                    style: const TextStyle(
                                        fontSize: 10, color: Colors.white54),
                                  ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (v, _) {
                                    final idx = v.toInt();
                                    if (idx < 0 || idx >= groups.length) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        groups[idx].substring(0, 3),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            barGroups: List.generate(groups.length, (i) {
                              final count = muscleMap[groups[i]] ?? 0;
                              final barColor = count >= 10 && count <= 20
                                  ? AppTheme.accentGreen
                                  : count > 20
                                      ? AppTheme.accentAmber
                                      : AppTheme.accentCyan;

                              return BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: count.toDouble(),
                                    width: 22,
                                    color: barColor,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(6),
                                    ),
                                  ),
                                ],
                              );
                            }),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 22),

          // ===================================================================
          // BAGIAN 3: BODY METRICS CHECK-IN, BMI & GRAFIK TREN
          // ===================================================================
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'BODY METRICS & BMI CHECK-IN',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: Colors.white60,
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(40, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () => _showBodyCheckInDialog(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Log Tubuh'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          bodyAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error memuat metrik tubuh: $e'),
            data: (bodyState) {
              final latest = bodyState.latest;
              final bmi = bodyState.latestBmi;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Ringkasan Snapshot + BMI Otomatis
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _MetricBadge(
                                label: 'BERAT BADAN',
                                value: latest?.weightKg != null
                                    ? '${_fmt(latest!.weightKg!)} kg'
                                    : '-',
                              ),
                              _MetricBadge(
                                label: 'PERUT (NAVEL)',
                                value: latest?.waistNavelCm != null
                                    ? '${_fmt(latest!.waistNavelCm!)} cm'
                                    : '-',
                              ),
                              _MetricBadge(
                                label: 'LENGAN (ARM)',
                                value: latest?.armCm != null
                                    ? '${_fmt(latest!.armCm!)} cm'
                                    : '-',
                              ),
                            ],
                          ),
                          const Divider(height: 20, color: Colors.white12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Tinggi: ${_fmt(bodyState.heightCm)} cm',
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.white60),
                              ),
                              if (bmi != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _bmiColor(bmi)
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'BMI: ${bmi.toStringAsFixed(1)} (${_bmiCategory(bmi)})',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: _bmiColor(bmi),
                                    ),
                                  ),
                                )
                              else
                                const Text(
                                  'BMI: Isi berat badan dulu',
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.white54),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Grafik Tren Garis (Weight / Navel / Arm)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SegmentedButton<int>(
                            segments: const [
                              ButtonSegment(value: 0, label: Text('Weight')),
                              ButtonSegment(value: 1, label: Text('Navel')),
                              ButtonSegment(value: 2, label: Text('Arm')),
                            ],
                            selected: {_selectedMetricChart},
                            onSelectionChanged: (s) {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedMetricChart = s.first);
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildBodyTrendChart(bodyState.records),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Daftar Riwayat Check-in Tubuh
                  ...bodyState.records.map((rec) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(
                          DateFormat('dd MMM yyyy').format(rec.recordedAt),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        subtitle: Text(
                          'BB: ${rec.weightKg != null ? "${_fmt(rec.weightKg!)} kg" : "-"} \u2022 '
                          'Perut: ${rec.waistNavelCm != null ? "${_fmt(rec.waistNavelCm!)} cm" : "-"} \u2022 '
                          'Lengan: ${rec.armCm != null ? "${_fmt(rec.armCm!)} cm" : "-"}'
                          '${rec.note != null && rec.note!.isNotEmpty ? "\n${rec.note}" : ""}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 19, color: AppTheme.accentCoral),
                          onPressed: () {
                            if (rec.id != null) {
                              HapticFeedback.mediumImpact();
                              ref
                                  .read(bodyMetricProvider.notifier)
                                  .deleteMetric(rec.id!);
                            }
                          },
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBodyTrendChart(List<BodyMetric> records) {
    final chronological = records.reversed.toList();
    final List<FlSpot> spots = [];
    final List<DateTime> dates = [];

    for (final rec in chronological) {
      double? val;
      if (_selectedMetricChart == 0) val = rec.weightKg;
      if (_selectedMetricChart == 1) val = rec.waistNavelCm;
      if (_selectedMetricChart == 2) val = rec.armCm;
      if (val != null) {
        spots.add(FlSpot(spots.length.toDouble(), val));
        dates.add(rec.recordedAt);
      }
    }

    if (spots.isEmpty) {
      return const SizedBox(
        height: 140,
        child: Center(
          child: Text(
            'Belum ada data grafik untuk metrik ini.',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ),
      );
    }

    final minY = spots.map((e) => e.y).reduce(math.min) - 2.0;
    final maxY = spots.map((e) => e.y).reduce(math.max) + 2.0;
    final lineColor = _selectedMetricChart == 0
        ? AppTheme.accentCyan
        : _selectedMetricChart == 1
            ? AppTheme.accentAmber
            : AppTheme.accentGreen;

    return SizedBox(
      height: 170,
      child: LineChart(
        LineChartData(
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: Colors.white10, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (v, _) => Text(
                  v.toStringAsFixed(0),
                  style: const TextStyle(fontSize: 10, color: Colors.white54),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (v, _) {
                  final idx = v.toInt();
                  if (idx < 0 || idx >= dates.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      DateFormat('dd/MM').format(dates[idx]),
                      style:
                          const TextStyle(fontSize: 10, color: Colors.white54),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: lineColor,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: lineColor.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showHeightDialog(BuildContext context) async {
    final currentH = ref.read(bodyMetricProvider).value?.heightCm ?? 170.0;
    final ctrl = TextEditingController(text: _fmt(currentH));

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Tinggi Badan (untuk BMI)'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Tinggi Badan (cm)',
            suffixText: 'cm',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final h = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (h != null && h > 50 && h < 260) {
                await ref.read(bodyMetricProvider.notifier).updateHeight(h);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _showBodyCheckInDialog(BuildContext context) async {
    final weightCtrl = TextEditingController();
    final navelCtrl = TextEditingController();
    final armCtrl = TextEditingController();
    final leftArmCtrl = TextEditingController();
    final rightArmCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Log Body Check-in'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: weightCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    const InputDecoration(labelText: 'Berat Badan (kg)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: navelCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Lingkar Perut / Navel (cm)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: armCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Lingkar Lengan Utama (cm)'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: leftArmCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Lengan Kiri (opsional)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: rightArmCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Lengan Kanan (opsional)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration:
                    const InputDecoration(labelText: 'Catatan (opsional)'),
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
            onPressed: () async {
              double? parseOpt(TextEditingController c) =>
                  double.tryParse(c.text.trim().replaceAll(',', '.'));

              final w = parseOpt(weightCtrl);
              final n = parseOpt(navelCtrl);
              final lArm = parseOpt(leftArmCtrl);
              final rArm = parseOpt(rightArmCtrl);
              double? arm = parseOpt(armCtrl);
              if (arm == null && lArm != null && rArm != null) {
                arm = (lArm + rArm) / 2.0;
              }

              if (w == null && n == null && arm == null) return;

              HapticFeedback.mediumImpact();
              await ref.read(bodyMetricProvider.notifier).addMetric(
                    BodyMetric(
                      recordedAt: DateTime.now(),
                      weightKg: w,
                      waistNavelCm: n,
                      armCm: arm,
                      leftArmCm: lArm,
                      rightArmCm: rArm,
                      note: noteCtrl.text.trim().isEmpty
                          ? null
                          : noteCtrl.text.trim(),
                    ),
                  );
              await ref.read(targetProvider.notifier).refresh();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddTargetDialog(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    final startValCtrl = TextEditingController(text: '0');
    final targetValCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'kg');

    String targetType = 'strength';
    String cycleType = 'biweekly';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Text('Buat Target Baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Judul Target (misal: Bench Press 80kg)',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: cycleType,
                  decoration: const InputDecoration(labelText: 'Siklus Waktu'),
                  items: const [
                    DropdownMenuItem(
                        value: 'biweekly', child: Text('Biweekly (14 Hari)')),
                    DropdownMenuItem(
                        value: 'monthly', child: Text('Monthly (30 Hari)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => cycleType = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: targetType,
                  decoration: const InputDecoration(labelText: 'Jenis Target'),
                  items: const [
                    DropdownMenuItem(
                        value: 'strength', child: Text('Strength (Beban Angkatan)')),
                    DropdownMenuItem(
                        value: 'frequency', child: Text('Frekuensi Sesi Latihan')),
                    DropdownMenuItem(
                        value: 'body_metric', child: Text('Body Metric (BB/Perut/Lengan)')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() {
                        targetType = v;
                        if (v == 'frequency') unitCtrl.text = 'sesi';
                        if (v == 'strength') unitCtrl.text = 'kg';
                      });
                    }
                  },
                ),
                if (targetType == 'strength') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: refCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Gerakan (harus sama persis)',
                      hintText: 'Contoh: Barbell Bench Press',
                    ),
                  ),
                ],
                if (targetType == 'body_metric') ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: 'weight',
                    decoration:
                        const InputDecoration(labelText: 'Metrik Tubuh'),
                    items: const [
                      DropdownMenuItem(
                          value: 'weight', child: Text('Berat Badan (kg)')),
                      DropdownMenuItem(
                          value: 'navel', child: Text('Lingkar Perut (cm)')),
                      DropdownMenuItem(
                          value: 'arm', child: Text('Lingkar Lengan (cm)')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        refCtrl.text = v;
                        unitCtrl.text = v == 'weight' ? 'kg' : 'cm';
                      }
                    },
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: startValCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Nilai Awal'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: targetValCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Target Akhir'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 65,
                      child: TextField(
                        controller: unitCtrl,
                        decoration: const InputDecoration(labelText: 'Unit'),
                      ),
                    ),
                  ],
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
              onPressed: () async {
                final title = titleCtrl.text.trim();
                final startV = double.tryParse(
                        startValCtrl.text.replaceAll(',', '.')) ??
                    0.0;
                final targetV = double.tryParse(
                    targetValCtrl.text.replaceAll(',', '.'));
                if (title.isEmpty || targetV == null) return;

                final now = DateTime.now();
                final endDate = cycleType == 'biweekly'
                    ? now.add(const Duration(days: 14))
                    : now.add(const Duration(days: 30));

                HapticFeedback.mediumImpact();
                await ref.read(targetProvider.notifier).addTarget(
                      GoalTarget(
                        title: title,
                        targetType: targetType,
                        cycleType: cycleType,
                        referenceName: refCtrl.text.trim().isEmpty
                            ? (targetType == 'body_metric' ? 'weight' : null)
                            : refCtrl.text.trim(),
                        startValue: startV,
                        currentValue: startV,
                        targetValue: targetV,
                        unit: unitCtrl.text.trim().isEmpty
                            ? 'kg'
                            : unitCtrl.text.trim(),
                        startDate: now,
                        endDate: endDate,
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
}

class _MetricBadge extends StatelessWidget {
  final String label;
  final String value;

  const _MetricBadge({required this.label, required this.value});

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
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}