import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/word.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  Database? _db;
  SharedPreferences? _prefs;

  static const _kActiveBook = 'active_book_id';
  static const _kDailyLimit = 'daily_new_limit';
  static const _kAccent = 'accent_type';
  static const _kAutoSpeak = 'auto_speak';
  static const _kSlowSpeech = 'slow_speech';
  static const _kTheme = 'theme_pref';
  static const _kStudyMode = 'study_mode';
  static const _kStreakCount = 'streak_count';
  static const _kLastStudyDate = 'last_study_date';
  static const _kTodayDate = 'today_count_date';
  static const _kTodayReviewed = 'today_reviewed_count';

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    if (_db != null) return;
    final dbPath = p.join(await getDatabasesPath(), 'kong_word.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE word_progress (
            book_id TEXT NOT NULL,
            word TEXT NOT NULL,
            reps INTEGER NOT NULL DEFAULT 0,
            lapses INTEGER NOT NULL DEFAULT 0,
            stability REAL NOT NULL DEFAULT 0,
            difficulty REAL NOT NULL DEFAULT 5,
            due_at INTEGER NOT NULL DEFAULT 0,
            last_reviewed_at INTEGER NOT NULL DEFAULT 0,
            is_favorite INTEGER NOT NULL DEFAULT 0,
            is_mastered INTEGER NOT NULL DEFAULT 0,
            wrong_count INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (book_id, word)
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_book_due ON word_progress (book_id, due_at)',
        );
      },
    );
  }

  SharedPreferences get prefs => _prefs!;
  Database get db => _db!;

  AppSettings loadSettings() {
    final pr = prefs;
    final activeBook = pr.getString(_kActiveBook) ?? 'ielts';
    final dailyLimit = pr.getInt(_kDailyLimit) ?? 20;
    final accentIdx = pr.getInt(_kAccent) ?? 0;
    final autoSpeak = pr.getBool(_kAutoSpeak) ?? true;
    final slowSpeech = pr.getBool(_kSlowSpeech) ?? false;
    final themeIdx = pr.getInt(_kTheme) ?? 0;
    final modeIdx = pr.getInt(_kStudyMode) ?? 0;

    return AppSettings(
      activeBookId: activeBook,
      dailyNewLimit: dailyLimit,
      accent: AccentType.values[accentIdx.clamp(0, AccentType.values.length - 1)],
      autoSpeak: autoSpeak,
      slowSpeech: slowSpeech,
      themePreference: ThemePreference
          .values[themeIdx.clamp(0, ThemePreference.values.length - 1)],
      studyMode:
          StudyMode.values[modeIdx.clamp(0, StudyMode.values.length - 1)],
    );
  }

  Future<void> saveSettings(AppSettings s) async {
    final pr = prefs;
    await pr.setString(_kActiveBook, s.activeBookId);
    await pr.setInt(_kDailyLimit, s.dailyNewLimit);
    await pr.setInt(_kAccent, s.accent.index);
    await pr.setBool(_kAutoSpeak, s.autoSpeak);
    await pr.setBool(_kSlowSpeech, s.slowSpeech);
    await pr.setInt(_kTheme, s.themePreference.index);
    await pr.setInt(_kStudyMode, s.studyMode.index);
  }

  String _dateKey(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  int getTodayReviewedCount() {
    final today = _dateKey(DateTime.now());
    if (prefs.getString(_kTodayDate) != today) return 0;
    return prefs.getInt(_kTodayReviewed) ?? 0;
  }

  int getStreakDays() {
    final last = prefs.getString(_kLastStudyDate);
    if (last == null || last.isEmpty) return 0;
    final now = DateTime.now();
    final today = _dateKey(now);
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));
    if (last == today || last == yesterday) {
      return prefs.getInt(_kStreakCount) ?? 0;
    }
    return 0;
  }

  Future<void> recordStudyActivity() async {
    final now = DateTime.now();
    final today = _dateKey(now);
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));

    // Today's reviewed counter
    if (prefs.getString(_kTodayDate) != today) {
      await prefs.setString(_kTodayDate, today);
      await prefs.setInt(_kTodayReviewed, 1);
    } else {
      final cur = prefs.getInt(_kTodayReviewed) ?? 0;
      await prefs.setInt(_kTodayReviewed, cur + 1);
    }

    // Streak counter
    final last = prefs.getString(_kLastStudyDate);
    if (last == today) return;
    if (last == yesterday) {
      final streak = prefs.getInt(_kStreakCount) ?? 0;
      await prefs.setInt(_kStreakCount, streak + 1);
    } else {
      await prefs.setInt(_kStreakCount, 1);
    }
    await prefs.setString(_kLastStudyDate, today);
  }

  Future<Map<String, WordProgress>> loadBookProgress(String bookId) async {
    final rows = await db.query(
      'word_progress',
      where: 'book_id = ?',
      whereArgs: [bookId],
    );
    final map = <String, WordProgress>{};
    for (final row in rows) {
      final wp = WordProgress.fromMap(row);
      map[wp.word.toLowerCase()] = wp;
    }
    return map;
  }

  Future<void> upsertProgress(WordProgress progress) async {
    await db.insert(
      'word_progress',
      progress.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<BookStats> computeBookStats(String bookId, int totalWords) async {
    final rows = await db.query(
      'word_progress',
      where: 'book_id = ?',
      whereArgs: [bookId],
    );
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    var learned = 0;
    var mastered = 0;
    var due = 0;
    var fav = 0;
    var wrong = 0;

    for (final row in rows) {
      final wp = WordProgress.fromMap(row);
      if (wp.reps > 0 || wp.isMastered) learned++;
      if (wp.isMastered) mastered++;
      if (!wp.isMastered && wp.reps > 0 && wp.dueAt <= nowMs) due++;
      if (wp.isFavorite) fav++;
      if (wp.wrongCount > 0 && !wp.isMastered) wrong++;
    }

    return BookStats(
      totalWords: totalWords,
      learnedCount: learned,
      masteredCount: mastered,
      dueCount: due,
      favoriteCount: fav,
      wrongCount: wrong,
    );
  }

  Future<void> resetBook(String bookId) async {
    await db.delete(
      'word_progress',
      where: 'book_id = ?',
      whereArgs: [bookId],
    );
  }
}
