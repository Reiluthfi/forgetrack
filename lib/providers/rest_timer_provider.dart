import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/notification_service.dart';

class RestTimerState {
  final bool isRunning;
  final bool isPaused;
  final int remainingSeconds;
  final int totalSeconds;
  final String? exerciseName;
  final DateTime? targetEndTime;

  const RestTimerState({
    this.isRunning = false,
    this.isPaused = false,
    this.remainingSeconds = 0,
    this.totalSeconds = 90,
    this.exerciseName,
    this.targetEndTime,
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
    DateTime? targetEndTime,
  }) {
    return RestTimerState(
      isRunning: isRunning ?? this.isRunning,
      isPaused: isPaused ?? this.isPaused,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      exerciseName: exerciseName ?? this.exerciseName,
      targetEndTime: targetEndTime ?? this.targetEndTime,
    );
  }
}

class RestTimerNotifier extends Notifier<RestTimerState>
    with WidgetsBindingObserver {
  Timer? _ticker;

  @override
  RestTimerState build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      _ticker?.cancel();
    });
    return const RestTimerState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncWithRealClock();
    }
  }

  void _syncWithRealClock() {
    if (!state.isRunning || state.isPaused || state.targetEndTime == null) {
      return;
    }
    final diff = state.targetEndTime!.difference(DateTime.now()).inSeconds;
    if (diff <= 0) {
      _ticker?.cancel();
      HapticFeedback.heavyImpact();
      state = const RestTimerState();
    } else {
      state = state.copyWith(remainingSeconds: diff);
    }
  }

  void startTimer({required int seconds, required String exerciseName}) {
    if (seconds <= 0) return;
    _ticker?.cancel();

    final endTime = DateTime.now().add(Duration(seconds: seconds));

    state = RestTimerState(
      isRunning: true,
      isPaused: false,
      remainingSeconds: seconds,
      totalSeconds: seconds,
      exerciseName: exerciseName,
      targetEndTime: endTime,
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
      if (!state.isRunning || state.isPaused || state.targetEndTime == null) {
        return;
      }

      final remaining =
          state.targetEndTime!.difference(DateTime.now()).inSeconds;
      if (remaining <= 0) {
        timer.cancel();
        HapticFeedback.heavyImpact();
        if (state.exerciseName != null) {
          NotificationService.instance
              .showImmediateRestFinished(exerciseName: state.exerciseName!);
        }
        state = const RestTimerState();
      } else {
        state = state.copyWith(remainingSeconds: remaining);
      }
    });
  }

  void adjustTime(int deltaSeconds) {
    if (!state.isRunning) return;
    final nextRemaining = (state.remainingSeconds + deltaSeconds).clamp(1, 3600);
    final nextTotal =
        nextRemaining > state.totalSeconds ? nextRemaining : state.totalSeconds;
    final nextEnd = DateTime.now().add(Duration(seconds: nextRemaining));

    HapticFeedback.selectionClick();
    state = state.copyWith(
      remainingSeconds: nextRemaining,
      totalSeconds: nextTotal,
      targetEndTime: nextEnd,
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

    if (nextPaused) {
      _ticker?.cancel();
      NotificationService.instance.cancelRestTimerAlarm();
      state = state.copyWith(isPaused: true);
    } else {
      final resumedEnd =
          DateTime.now().add(Duration(seconds: state.remainingSeconds));
      state = state.copyWith(isPaused: false, targetEndTime: resumedEnd);
      if (state.exerciseName != null) {
        NotificationService.instance.scheduleRestTimerAlarm(
          secondsFromNow: state.remainingSeconds,
          exerciseName: state.exerciseName!,
        );
      }
      _startTicker();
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
    NotifierProvider<RestTimerNotifier, RestTimerState>(
        RestTimerNotifier.new);