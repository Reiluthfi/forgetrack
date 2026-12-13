import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/main_navigation_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Langsung render UI agar splash screen segera hilang
  runApp(const ProviderScope(child: GymTrackerApp()));

  // Jalankan inisialisasi notifikasi di background dengan pengaman error
  unawaited(_initServicesSafe());
}

Future<void> _initServicesSafe() async {
  try {
    await NotificationService.instance.init();
  } catch (e) {
    debugPrint('Init service warning: $e');
  }
}

class GymTrackerApp extends StatelessWidget {
  const GymTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ForgeTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const MainNavigationScreen(),
    );
  }
}