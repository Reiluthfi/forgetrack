import 'package:flutter/services.dart';

class WakelockService {
  WakelockService._();
  static const MethodChannel _channel = MethodChannel('gym_tracker/wakelock');

  static bool _isEnabled = false;
  static bool get isEnabled => _isEnabled;

  static Future<void> enable() async {
    try {
      await _channel.invokeMethod('enable');
      _isEnabled = true;
    } catch (_) {
      // Abaikan jika berjalan di platform non-Android
    }
  }

  static Future<void> disable() async {
    try {
      await _channel.invokeMethod('disable');
      _isEnabled = false;
    } catch (_) {
      // Abaikan jika berjalan di platform non-Android
    }
  }

  static Future<void> toggle() async {
    if (_isEnabled) {
      await disable();
    } else {
      await enable();
    }
  }
}