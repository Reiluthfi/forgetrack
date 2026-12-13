import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/notification_service.dart';

class RestTimerState {
  final bool isRunning;
  final bool isPaused;
  final int remainingSeconds;
  final int totalSeconds;
  final String? exerciseName;

  const RestTimerState({
    this.isRunning = false,
    this.isPaused = false,
    this.remainingSeconds = 0,
    this.totalSeconds = 90,
    this.exerciseName,
  });

  double get progress {
    if (totalSeconds <= 0) return 0.0;
    return (remainingSeconds / totalSeconds).clamp(0.0, 1.0);
  }

  RestTimerState copyWith({
    bool? isRunning,
    bool? isPaused,
    int? remainingSeconds,
    int? totalSeconds,
    String? exerciseName,
  }) {
    return RestTimerState(
      isRunning: isRunning ?? this.isRunning,
      isPaused: isPaused ?? this.isPaused,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      exerciseName: exerciseName ?? this.exerciseName,
    );
  }
}

class RestTimerNotifier extends Notifier<RestTimerState> {
  Timer? _ticker;

  @override
  RestTimerState build() {
    ref.onDispose(() {
      _ticker?.cancel();
    });
    return const RestTimerState();
  }

  void startTimer({required int seconds, required String exerciseName}) {
    if (seconds <= 0) return;
    _ticker?.cancel();

    state = RestTimerState(
      isRunning: true,
      isPaused: false,
      remainingSeconds: seconds,
      totalSeconds: seconds,
      exerciseName: exerciseName,
    );

    NotificationService.instance.scheduleRestTimerAlarm(
      secondsFromNow: seconds,
      exerciseName: exerciseName,
    );

    _startTicker();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!state.isRunning || state.isPaused) return;

      if (state.remainingSeconds <= 1) {
        timer.cancel();
        HapticFeedback.heavyImpact();
        state = const RestTimerState();
      } else {
        state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
      }
    });
  }

  void adjustTime(int deltaSeconds) {
    if (!state.isRunning) return;
    final nextRemaining = (state.remainingSeconds + deltaSeconds).clamp(1, 3600);
    final nextTotal =
        nextRemaining > state.totalSeconds ? nextRemaining : state.totalSeconds;

    HapticFeedback.selectionClick();
    state = state.copyWith(
      remainingSeconds: nextRemaining,
      totalSeconds: nextTotal,
    );

    if (!state.isPaused && state.exerciseName != null) {
      NotificationService.instance.scheduleRestTimerAlarm(
        secondsFromNow: nextRemaining,
        exerciseName: state.exerciseName!,
      );
    }
  }

  void togglePause() {
    if (!state.isRunning) return;
    HapticFeedback.selectionClick();
    final nextPaused = !state.isPaused;
    state = state.copyWith(isPaused: nextPaused);

    if (nextPaused) {
      NotificationService.instance.cancelRestTimerAlarm();
    } else if (state.exerciseName != null) {
      NotificationService.instance.scheduleRestTimerAlarm(
        secondsFromNow: state.remainingSeconds,
        exerciseName: state.exerciseName!,
      );
    }
  }

  void skipTimer() {
    _ticker?.cancel();
    HapticFeedback.lightImpact();
    NotificationService.instance.cancelRestTimerAlarm();
    state = const RestTimerState();
  }
}

final restTimerProvider =
    NotifierProvider<RestTimerNotifier, RestTimerState>(RestTimerNotifier.new);