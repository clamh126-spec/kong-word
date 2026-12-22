enum StudyMode {
  read,
  listen;

  String get label => this == StudyMode.read ? '看词选义' : '听音选义';
  String get shortLabel => this == StudyMode.read ? '看词' : '听读';
}

enum ThemePreference {
  system,
  light,
  dark;

  String get label {
    switch (this) {
      case ThemePreference.system:
        return '跟随系统';
      case ThemePreference.light:
        return '浅色';
      case ThemePreference.dark:
        return '深色';
    }
  }
}

enum AccentType {
  us,
  uk;

  String get label => this == AccentType.us ? '美音 US' : '英音 UK';
  String get locale => this == AccentType.us ? 'en-US' : 'en-GB';
}

class WordBookMeta {
  final String id;
  final String title;
  final String subtitle;
  final String assetPath;

  const WordBookMeta({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.assetPath,
  });

  static const List<WordBookMeta> builtIn = [
    WordBookMeta(
      id: 'ielts',
      title: '雅思核心',
      subtitle: 'IELTS 高频与听力阅读词',
      assetPath: 'assets/dicts/ielts.json',
    ),
    WordBookMeta(
      id: 'cet4',
      title: '四级词汇',
      subtitle: 'CET-4 大学英语四级',
      assetPath: 'assets/dicts/cet4.json',
    ),
    WordBookMeta(
      id: 'cet6',
      title: '六级词汇',
      subtitle: 'CET-6 大学英语六级',
      assetPath: 'assets/dicts/cet6.json',
    ),
    WordBookMeta(
      id: 'daily',
      title: '日常交流',
      subtitle: '朗文交际高频 3000 词',
      assetPath: 'assets/dicts/daily.json',
    ),
  ];

  static WordBookMeta byId(String id) {
    return builtIn.firstWhere(
      (b) => b.id == id,
      orElse: () => builtIn.first,
    );
  }
}

class WordEntry {
  final String word;
  final String usPhone;
  final String ukPhone;
  final String meaning;
  final String sentence;
  final String sentenceZh;

  const WordEntry({
    required this.word,
    required this.usPhone,
    required this.ukPhone,
    required this.meaning,
    required this.sentence,
    required this.sentenceZh,
  });

  factory WordEntry.fromJson(Map<String, dynamic> json) {
    return WordEntry(
      word: (json['w'] ?? '').toString().trim(),
      usPhone: (json['us'] ?? '').toString().trim(),
      ukPhone: (json['uk'] ?? '').toString().trim(),
      meaning: (json['m'] ?? '').toString().trim(),
      sentence: (json['s'] ?? '').toString().trim(),
      sentenceZh: (json['sz'] ?? '').toString().trim(),
    );
  }

  String phoneFor(AccentType accent) {
    final p = accent == AccentType.us ? usPhone : ukPhone;
    final fallback = accent == AccentType.us ? ukPhone : usPhone;
    final chosen = p.isNotEmpty ? p : fallback;
    if (chosen.isEmpty) return '';
    return chosen.startsWith('/') ? chosen : '/$chosen/';
  }

  String get shortMeaning {
    final cleaned = meaning.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.length <= 28) return cleaned;
    final cut = cleaned.split(RegExp(r'[；;]'));
    if (cut.isNotEmpty && cut.first.trim().isNotEmpty) {
      final first = cut.first.trim();
      return first.length <= 32 ? first : '${first.substring(0, 30)}…';
    }
    return '${cleaned.substring(0, 26)}…';
  }
}

class WordProgress {
  final String bookId;
  final String word;
  final int reps;
  final int lapses;
  final double stability;
  final double difficulty;
  final int dueAt; // epoch millis
  final int lastReviewedAt; // epoch millis
  final bool isFavorite;
  final bool isMastered;
  final int wrongCount;

  const WordProgress({
    required this.bookId,
    required this.word,
    this.reps = 0,
    this.lapses = 0,
    this.stability = 0.0,
    this.difficulty = 5.0,
    this.dueAt = 0,
    this.lastReviewedAt = 0,
    this.isFavorite = false,
    this.isMastered = false,
    this.wrongCount = 0,
  });

  WordProgress copyWith({
    int? reps,
    int? lapses,
    double? stability,
    double? difficulty,
    int? dueAt,
    int? lastReviewedAt,
    bool? isFavorite,
    bool? isMastered,
    int? wrongCount,
  }) {
    return WordProgress(
      bookId: bookId,
      word: word,
      reps: reps ?? this.reps,
      lapses: lapses ?? this.lapses,
      stability: stability ?? this.stability,
      difficulty: difficulty ?? this.difficulty,
      dueAt: dueAt ?? this.dueAt,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      isFavorite: isFavorite ?? this.isFavorite,
      isMastered: isMastered ?? this.isMastered,
      wrongCount: wrongCount ?? this.wrongCount,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'book_id': bookId,
      'word': word,
      'reps': reps,
      'lapses': lapses,
      'stability': stability,
      'difficulty': difficulty,
      'due_at': dueAt,
      'last_reviewed_at': lastReviewedAt,
      'is_favorite': isFavorite ? 1 : 0,
      'is_mastered': isMastered ? 1 : 0,
      'wrong_count': wrongCount,
    };
  }

  factory WordProgress.fromMap(Map<String, Object?> map) {
    return WordProgress(
      bookId: (map['book_id'] ?? '') as String,
      word: (map['word'] ?? '') as String,
      reps: (map['reps'] ?? 0) as int,
      lapses: (map['lapses'] ?? 0) as int,
      stability: ((map['stability'] ?? 0.0) as num).toDouble(),
      difficulty: ((map['difficulty'] ?? 5.0) as num).toDouble(),
      dueAt: (map['due_at'] ?? 0) as int,
      lastReviewedAt: (map['last_reviewed_at'] ?? 0) as int,
      isFavorite: ((map['is_favorite'] ?? 0) as int) == 1,
      isMastered: ((map['is_mastered'] ?? 0) as int) == 1,
      wrongCount: (map['wrong_count'] ?? 0) as int,
    );
  }
}

class QuizQuestion {
  final WordEntry target;
  final List<String> options;
  final int correctIndex;

  const QuizQuestion({
    required this.target,
    required this.options,
    required this.correctIndex,
  });
}

class AppSettings {
  final String activeBookId;
  final int dailyNewLimit;
  final AccentType accent;
  final bool autoSpeak;
  final bool slowSpeech;
  final ThemePreference themePreference;
  final StudyMode studyMode;

  const AppSettings({
    this.activeBookId = 'ielts',
    this.dailyNewLimit = 20,
    this.accent = AccentType.us,
    this.autoSpeak = true,
    this.slowSpeech = false,
    this.themePreference = ThemePreference.system,
    this.studyMode = StudyMode.read,
  });

  AppSettings copyWith({
    String? activeBookId,
    int? dailyNewLimit,
    AccentType? accent,
    bool? autoSpeak,
    bool? slowSpeech,
    ThemePreference? themePreference,
    StudyMode? studyMode,
  }) {
    return AppSettings(
      activeBookId: activeBookId ?? this.activeBookId,
      dailyNewLimit: dailyNewLimit ?? this.dailyNewLimit,
      accent: accent ?? this.accent,
      autoSpeak: autoSpeak ?? this.autoSpeak,
      slowSpeech: slowSpeech ?? this.slowSpeech,
      themePreference: themePreference ?? this.themePreference,
      studyMode: studyMode ?? this.studyMode,
    );
  }
}

class BookStats {
  final int totalWords;
  final int learnedCount;
  final int masteredCount;
  final int dueCount;
  final int favoriteCount;
  final int wrongCount;

  const BookStats({
    this.totalWords = 0,
    this.learnedCount = 0,
    this.masteredCount = 0,
    this.dueCount = 0,
    this.favoriteCount = 0,
    this.wrongCount = 0,
  });

  double get progress =>
      totalWords <= 0 ? 0.0 : (learnedCount / totalWords).clamp(0.0, 1.0);
}
