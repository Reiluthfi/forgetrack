import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserSettings {
  final double heightCm;
  final String gymName;
  final int defaultRestSeconds;
  final bool soundAlertEnabled;

  const UserSettings({
    this.heightCm = 172.0,
    this.gymName = 'My Home / Local Gym',
    this.defaultRestSeconds = 90,
    this.soundAlertEnabled = true,
  });

  UserSettings copyWith({
    double? heightCm,
    String? gymName,
    int? defaultRestSeconds,
    bool? soundAlertEnabled,
  }) {
    return UserSettings(
      heightCm: heightCm ?? this.heightCm,
      gymName: gymName ?? this.gymName,
      defaultRestSeconds: defaultRestSeconds ?? this.defaultRestSeconds,
      soundAlertEnabled: soundAlertEnabled ?? this.soundAlertEnabled,
    );
  }
}

class SettingsNotifier extends AsyncNotifier<UserSettings> {
  static const _kHeight = 'user_height_cm';
  static const _kGymName = 'active_gym_name';
  static const _kRestSec = 'default_rest_seconds';
  static const _kSound = 'sound_alert_enabled';

  @override
  Future<UserSettings> build() async {
    final prefs = await SharedPreferences.getInstance();
    return UserSettings(
      heightCm: prefs.getDouble(_kHeight) ?? 172.0,
      gymName: prefs.getString(_kGymName) ?? 'My Home / Local Gym',
      defaultRestSeconds: prefs.getInt(_kRestSec) ?? 90,
      soundAlertEnabled: prefs.getBool(_kSound) ?? true,
    );
  }

  Future<void> updateHeight(double heightCm) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kHeight, heightCm);
    final current = state.valueOrNull ?? const UserSettings();
    state = AsyncData(current.copyWith(heightCm: heightCm));
  }

  Future<void> updateGymName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kGymName, name);
    final current = state.valueOrNull ?? const UserSettings();
    state = AsyncData(current.copyWith(gymName: name));
  }

  Future<void> updateDefaultRest(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kRestSec, seconds);
    final current = state.valueOrNull ?? const UserSettings();
    state = AsyncData(current.copyWith(defaultRestSeconds: seconds));
  }

  Future<void> toggleSoundAlert(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSound, enabled);
    final current = state.valueOrNull ?? const UserSettings();
    state = AsyncData(current.copyWith(soundAlertEnabled: enabled));
  }
}

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, UserSettings>(SettingsNotifier.new);