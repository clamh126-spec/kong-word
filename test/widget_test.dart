import 'package:flutter_test/flutter_test.dart';
import 'package:kong_word/models/word.dart';
import 'package:kong_word/services/fsrs_scheduler.dart';

void main() {
  test('FSRS schedules longer interval after good reviews', () {
    final now = DateTime(2026, 12, 22, 12, 0);
    final initial = const WordProgress(bookId: 'ielts', word: 'cancel');

    final first = FsrsScheduler.schedule(
      current: initial,
      rating: FsrsRating.good,
      now: now,
    );
    expect(first.reps, 1);
    expect(first.dueAt > now.millisecondsSinceEpoch, isTrue);

    final second = FsrsScheduler.schedule(
      current: first,
      rating: FsrsRating.good,
      now: now.add(const Duration(days: 1)),
    );
    expect(second.reps, 2);
    expect(second.stability > first.stability, isTrue);
  });

  test('FSRS resets short interval and increments wrongCount on again', () {
    final now = DateTime(2026, 12, 22, 12, 0);
    final learned = WordProgress(
      bookId: 'cet4',
      word: 'discourage',
      reps: 3,
      stability: 8.0,
      difficulty: 4.0,
      lastReviewedAt: now.subtract(const Duration(days: 5)).millisecondsSinceEpoch,
    );

    final lapsed = FsrsScheduler.schedule(
      current: learned,
      rating: FsrsRating.again,
      now: now,
    );
    expect(lapsed.lapses, 1);
    expect(lapsed.wrongCount, 1);
    expect(lapsed.stability < learned.stability, isTrue);
    expect(lapsed.dueAt - now.millisecondsSinceEpoch, 10 * 60 * 1000);
  });
}
