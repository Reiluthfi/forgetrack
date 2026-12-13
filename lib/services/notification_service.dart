import 'dart:typed_data';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _restTimerNotificationId = 1001;
  static const String _channelId = 'gym_rest_timer_alarm_v2';
  static const String _channelName = 'Rest Timer Alarm';

  Future<void> init() async {
    tz.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(initSettings);

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();
  }

  NotificationDetails _buildDetails() {
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Notifikasi saat waktu istirahat antar set selesai',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 500, 200, 500]),
      audioAttributesUsage: AudioAttributesUsage.alarm,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
    );
    return NotificationDetails(android: androidDetails);
  }

  Future<void> scheduleRestTimerAlarm({
    required int secondsFromNow,
    required String exerciseName,
  }) async {
    if (secondsFromNow <= 0) return;
    await cancelRestTimerAlarm();

    final scheduledTime = tz.TZDateTime.now(tz.local)
        .add(Duration(seconds: secondsFromNow));
    final details = _buildDetails();

    try {
      await _plugin.zonedSchedule(
        _restTimerNotificationId,
        'Waktu Istirahat Selesai!',
        'Lanjut set berikutnya: $exerciseName',
        scheduledTime,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        _restTimerNotificationId,
        'Waktu Istirahat Selesai!',
        'Lanjut set berikutnya: $exerciseName',
        scheduledTime,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  Future<void> showImmediateRestFinished({
    required String exerciseName,
  }) async {
    await cancelRestTimerAlarm();
    await _plugin.show(
      _restTimerNotificationId,
      'Waktu Istirahat Selesai!',
      'Lanjut set berikutnya: $exerciseName',
      _buildDetails(),
    );
  }

  Future<void> cancelRestTimerAlarm() async {
    await _plugin.cancel(_restTimerNotificationId);
  }
}