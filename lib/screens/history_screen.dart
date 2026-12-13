import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../database/database_helper.dart';
import '../models/workout_session_model.dart';
import '../providers/body_metric_provider.dart';
import '../providers/equipment_provider.dart';
import '../providers/history_provider.dart';
import '../providers/target_provider.dart';
import '../providers/template_provider.dart';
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

  /// Membuat format teks bersih siap copy-paste untuk 1 sesi atau banyak sesi
  String _buildCopyableLogText(List<WorkoutSession> sessions) {
    final buffer = StringBuffer();
    buffer.writeln('=== GYM TRACKER WORKOUT LOG ===');
    buffer.writeln();

    for (final session in sessions) {
      final dt = session.completedAt ?? session.startedAt;
      buffer.writeln('[${session.name}]');
      buffer.writeln(
          'Tanggal : ${_formatDayHeader(dt)} (${DateFormat('HH:mm').format(dt)})');
      buffer.writeln(
          'Durasi  : ${_formatDuration(session.durationSeconds)} | Total Volume: ${_fmtNum(session.totalVolumeKg)} kg');
      buffer.writeln('----------------------------------------');

      for (final ex in session.exercises) {
        final ssTag = (ex.supersetGroup != null && ex.supersetGroup!.isNotEmpty)
            ? '[${ex.supersetGroup}] '
            : '';
        final uniTag = ex.isUnilateral ? ' (Unilateral x2)' : '';
        buffer.writeln('* $ssTag${ex.exerciseName} (${ex.muscleGroup})$uniTag');

        for (int i = 0; i < ex.sets.length; i++) {
          final st = ex.sets[i];
          final status = st.isCompleted ? 'v' : ' ';
          final typeTag = st.setType != 'Working' ? ' [${st.setType}]' : '';
          final prTag = st.isPr ? ' [NEW PR!]' : '';
          final rmTag = st.estimated1Rm > 0
              ? ' (1RM ~${_fmtNum(st.estimated1Rm)} kg)'
              : '';
          buffer.writeln(
              '  [$status] Set ${i + 1}: ${_fmtNum(st.weightKg)} kg x ${st.reps} reps$typeTag$rmTag$prTag');
        }
      }
      buffer.writeln();
    }

    return buffer.toString().trim();
  }

  Future<void> _copySessionsToClipboard(
    BuildContext context,
    List<WorkoutSession> sessions, {
    String label = 'Log latihan',
  }) async {
    if (sessions.isEmpty) return;
    final text = _buildCopyableLogText(sessions);
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.accentCyan,
          content: Text(
            '$label disalin ke clipboard (siap paste)!',
            style: const TextStyle(
                color: Colors.black, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }
  }

  /// Membuat dan menyimpan laporan PDF dari daftar sesi latihan
  Future<void> _exportSessionsToPdf(
    BuildContext context,
    List<WorkoutSession> sessions, {
    String? customPrefix,
  }) async {
    if (sessions.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak ada riwayat latihan untuk diekspor ke PDF.')),
        );
      }
      return;
    }

    try {
      HapticFeedback.mediumImpact();
      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          build: (pw.Context pdfCtx) {
            final widgets = <pw.Widget>[
              pw.Text(
                'GYM TRACKER - WORKOUT LOG REPORT',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Diekspor pada: ${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now())} | Total Sesi: ${sessions.length}',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
              pw.Divider(thickness: 1.5),
              pw.SizedBox(height: 8),
            ];

            for (final session in sessions) {
              final dt = session.completedAt ?? session.startedAt;
              widgets.add(
                pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 14),
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            session.name,
                            style: pw.TextStyle(
                              fontSize: 13,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            '${_formatDayHeader(dt)} (${DateFormat('HH:mm').format(dt)})',
                            style: const pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey700),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Durasi: ${_formatDuration(session.durationSeconds)}   |   Total Volume: ${_fmtNum(session.totalVolumeKg)} kg',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blueGrey800,
                        ),
                      ),
                      pw.Divider(color: PdfColors.grey300),
                      ...session.exercises.map((ex) {
                        final ssTag = (ex.supersetGroup != null &&
                                ex.supersetGroup!.isNotEmpty)
                            ? '[${ex.supersetGroup}] '
                            : '';
                        final uniTag =
                            ex.isUnilateral ? ' (Unilateral x2)' : '';
                        return pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 6),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                '$ssTag${ex.exerciseName} (${ex.muscleGroup})$uniTag',
                                style: pw.TextStyle(
                                  fontSize: 11,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.SizedBox(height: 2),
                              ...ex.sets.asMap().entries.map((entry) {
                                final sNum = entry.key + 1;
                                final st = entry.value;
                                final status = st.isCompleted ? 'Selesai' : 'Skip';
                                final prText = st.isPr ? '  [PR]' : '';
                                final rmText = st.estimated1Rm > 0
                                    ? '  (1RM ~${_fmtNum(st.estimated1Rm)} kg)'
                                    : '';
                                return pw.Text(
                                  '   Set $sNum: ${_fmtNum(st.weightKg)} kg x ${st.reps} reps  ($status)$rmText$prText',
                                  style: const pw.TextStyle(fontSize: 10),
                                );
                              }),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            }

            return widgets;
          },
        ),
      );

      final pdfBytes = await pdf.save();
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final prefix = customPrefix ?? 'gym_tracker_history';
      final fileName = '${prefix}_$stamp.pdf';

      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan Laporan PDF Workout',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: pdfBytes,
      );

      if (savedPath != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.accentGreen,
            content: Text(
              'PDF berhasil disimpan: $fileName',
              style: const TextStyle(
                  color: Colors.black, fontWeight: FontWeight.bold),
            ),
          ),
        );
      } else {
        final dir = await getApplicationDocumentsDirectory();
        final fallbackFile = File('${dir.path}/$fileName');
        await fallbackFile.writeAsBytes(pdfBytes);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF: $e')),
        );
      }
    }
  }

  Future<void> _exportJsonBackup(BuildContext context) async {
    try {
      HapticFeedback.mediumImpact();
      final jsonStr = await DatabaseHelper.instance.exportDatabaseToJson();
      final bytes = Uint8List.fromList(utf8.encode(jsonStr));
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final fileName = 'gym_tracker_backup_$stamp.json';

      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan Backup JSON Gym Tracker',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: bytes,
      );

      if (savedPath != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.accentGreen,
            content: Text(
              'Backup JSON disimpan: $fileName',
              style: const TextStyle(
                  color: Colors.black, fontWeight: FontWeight.bold),
            ),
          ),
        );
      } else {
        final dir = await getApplicationDocumentsDirectory();
        final fallbackFile = File('${dir.path}/$fileName');
        await fallbackFile.writeAsString(jsonStr);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal ekspor backup JSON: $e')),
        );
      }
    }
  }

  Future<void> _importJsonBackup(
    BuildContext context,
    WidgetRef ref,
  ) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      String jsonContent;
      if (file.bytes != null) {
        jsonContent = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        jsonContent = await File(file.path!).readAsString();
      } else {
        return;
      }

      if (!context.mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Text('Restore Backup JSON?'),
          content: const Text(
            'Seluruh data saat ini akan diganti dengan data dari file backup JSON yang dipilih. Lanjutkan?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Restore Sekarang'),
            ),
          ],
        ),
      );

      if (confirm != true) return;

      HapticFeedback.heavyImpact();
      await DatabaseHelper.instance.importDatabaseFromJson(jsonContent);

      await ref.read(equipmentProvider.notifier).refresh();
      await ref.read(templateProvider.notifier).refresh();
      await ref.read(historyProvider.notifier).refresh();
      await ref.read(targetProvider.notifier).refresh();
      await ref.read(bodyMetricProvider.notifier).refresh();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTheme.accentGreen,
            content: Text(
              'Restore data JSON berhasil!',
              style:
                  TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File backup tidak valid: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(historyProvider);
    final currentSessions = historyAsync.value ?? const <WorkoutSession>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout History'),
        actions: [
          IconButton(
            tooltip: 'Copy Semua Log (Teks)',
            icon: const Icon(Icons.copy_all_rounded, color: Colors.white70),
            onPressed: () => _copySessionsToClipboard(
              context,
              currentSessions,
              label: 'Seluruh log latihan',
            ),
          ),
          IconButton(
            tooltip: 'Export PDF',
            icon: const Icon(Icons.picture_as_pdf_rounded,
                color: AppTheme.accentAmber),
            onPressed: () => _exportSessionsToPdf(context, currentSessions),
          ),
          PopupMenuButton<String>(
            tooltip: 'Backup & Restore JSON',
            icon: const Icon(Icons.settings_backup_restore_rounded,
                color: AppTheme.accentCyan),
            onSelected: (val) {
              if (val == 'export_json') {
                _exportJsonBackup(context);
              } else if (val == 'import_json') {
                _importJsonBackup(context, ref);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'export_json',
                child: Row(
                  children: [
                    Icon(Icons.upload_file_rounded,
                        size: 18, color: AppTheme.accentCyan),
                    SizedBox(width: 10),
                    Text('Export Backup JSON'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'import_json',
                child: Row(
                  children: [
                    Icon(Icons.download_rounded,
                        size: 18, color: AppTheme.accentGreen),
                    SizedBox(width: 10),
                    Text('Import / Restore JSON'),
                  ],
                ),
              ),
            ],
          ),
        ],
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
                      'Selesaikan sesi latihan pertama Anda di tab Workout atau restore dari file JSON di menu pojok kanan atas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  ],
                ),
              ),
            );
          }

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
                        Row(
                          children: [
                            Text(
                              '${daySessions.length} sesi \u2022 ${_fmtNum(dailyTotalVolume)} kg',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white60,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => _copySessionsToClipboard(
                                context,
                                daySessions,
                                label: 'Log ${_formatDayHeader(sampleDate)}',
                              ),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.copy_rounded,
                                    size: 16, color: Colors.white54),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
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
                                      margin: const EdgeInsets.only(right: 6),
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
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Copy Teks Sesi Ini',
                                    icon: const Icon(Icons.copy_rounded,
                                        size: 18, color: AppTheme.accentCyan),
                                    onPressed: () => _copySessionsToClipboard(
                                      context,
                                      [session],
                                      label: 'Log "${session.name}"',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Pukul $timeStr \u2022 Durasi ${_formatDuration(session.durationSeconds)} \u2022 Tonase ${_fmtNum(session.totalVolumeKg)} kg',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white60,
                                ),
                              ),
                              const Divider(height: 18, color: Colors.white12),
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
                                    'Tap untuk rincian & export PDF sesi',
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
                  IconButton(
                    tooltip: 'Copy Teks Log',
                    icon: const Icon(Icons.copy_rounded,
                        color: AppTheme.accentCyan),
                    onPressed: () => _copySessionsToClipboard(
                      context,
                      [session],
                      label: 'Log "${session.name}"',
                    ),
                  ),
                  IconButton(
                    tooltip: 'Export PDF Sesi Ini',
                    icon: const Icon(Icons.picture_as_pdf_rounded,
                        color: AppTheme.accentAmber),
                    onPressed: () => _exportSessionsToPdf(
                      context,
                      [session],
                      customPrefix: 'workout_${session.name.replaceAll(' ', '_').toLowerCase()}',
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