import 'dart:math' as math;

import '../models/word.dart';

/// Simplified FSRS (Free Spaced Repetition Scheduler) rating scale
/// mapped cleanly to the four-choice quiz outcomes.
enum FsrsRating {
  again, // wrong answer
  good, // correct answer
}

class FsrsScheduler {
  static const int _dayMs = 24 * 60 * 60 * 1000;
  static const double _targetRetention = 0.9;

  /// Compute updated [WordProgress] after a review.
  static WordProgress schedule({
    required WordProgress current,
    required FsrsRating rating,
    DateTime? now,
  }) {
    final ts = (now ?? DateTime.now()).millisecondsSinceEpoch;

    if (rating == FsrsRating.again) {
      final nextDifficulty = (current.difficulty + 0.85).clamp(1.0, 10.0);
      final nextStability = current.stability <= 0
          ? 0.4
          : math.max(0.4, current.stability * 0.45);
      // Requeue in 10 minutes (also reinserted immediately in current session).
      const retryMs = 10 * 60 * 1000;
      return current.copyWith(
        reps: current.reps + 1,
        lapses: current.lapses + 1,
        difficulty: nextDifficulty,
        stability: nextStability,
        dueAt: ts + retryMs,
        lastReviewedAt: ts,
        wrongCount: current.wrongCount + 1,
      );
    }

    // Correct (Good)
    final double nextDifficulty;
    final double nextStability;
    final double intervalDays;

    if (current.reps == 0 || current.stability <= 0) {
      nextDifficulty = (current.difficulty - 0.15).clamp(1.0, 10.0);
      nextStability = 1.0;
      intervalDays = 1.0;
    } else {
      final elapsedDays = current.lastReviewedAt > 0
          ? math.max(0.1, (ts - current.lastReviewedAt) / _dayMs)
          : current.stability;
      // Retrievability curve inspired by FSRS power forgetting curve.
      final retrievability =
          math.pow(1.0 + elapsedDays / (9.0 * current.stability), -1.0).toDouble();
      final difficultyFactor = (11.0 - current.difficulty) / 6.0;
      final growth = 1.0 +
          0.95 *
              difficultyFactor *
              math.pow(current.stability, -0.18) *
              (math.exp(0.9 * (1.0 - retrievability)) - 1.0 + 0.6);
      nextStability = (current.stability * math.max(1.3, growth)).clamp(1.0, 365.0);
      nextDifficulty = (current.difficulty - 0.25).clamp(1.0, 10.0);
      // Convert stability to interval at desired retention.
      intervalDays = (nextStability * (9.0 * (1.0 / _targetRetention - 1.0)))
          .clamp(1.0, 180.0);
    }

    final roundedDays = intervalDays.round().clamp(1, 180);
    return current.copyWith(
      reps: current.reps + 1,
      difficulty: nextDifficulty,
      stability: nextStability,
      dueAt: ts + roundedDays * _dayMs,
      lastReviewedAt: ts,
    );
  }

  /// Human-readable hint for the next scheduled interval.
  static String formatInterval(int dueAtMs, {DateTime? now}) {
    final diffMs = dueAtMs - (now ?? DateTime.now()).millisecondsSinceEpoch;
    if (diffMs <= 60 * 1000) return '稍后巩固';
    final minutes = (diffMs / 60000).round();
    if (minutes < 60) return '$minutes 分钟后复习';
    final hours = (minutes / 60).round();
    if (hours < 24) return '$hours 小时后复习';
    final days = (hours / 24).round();
    return '$days 天后复习';
  }
}
