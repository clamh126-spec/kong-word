import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'models/word.dart';
import 'screens/books_screen.dart';
import 'screens/home_screen.dart';
import 'screens/quiz_screen.dart';
import 'screens/settings_screen.dart';
import 'services/dict_service.dart';
import 'services/storage_service.dart';
import 'services/tts_service.dart';
import 'theme/kong_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.instance.init();
  final initialSettings = StorageService.instance.loadSettings();
  await TtsService.instance.init(
    accent: initialSettings.accent,
    slow: initialSettings.slowSpeech,
  );
  runApp(KongApp(initialSettings: initialSettings));
}

class KongApp extends StatefulWidget {
  final AppSettings initialSettings;

  const KongApp({super.key, required this.initialSettings});

  @override
  State<KongApp> createState() => _KongAppState();
}

class _KongAppState extends State<KongApp> {
  late AppSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
  }

  ThemeMode get _themeMode {
    switch (_settings.themePreference) {
      case ThemePreference.system:
        return ThemeMode.system;
      case ThemePreference.light:
        return ThemeMode.light;
      case ThemePreference.dark:
        return ThemeMode.dark;
    }
  }

  Future<void> _updateSettings(AppSettings next) async {
    setState(() => _settings = next);
    await StorageService.instance.saveSettings(next);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '空',
      debugShowCheckedModeBanner: false,
      theme: KongTheme.light(),
      darkTheme: KongTheme.dark(),
      themeMode: _themeMode,
      home: KongShell(
        settings: _settings,
        onSettingsChanged: _updateSettings,
      ),
    );
  }
}

class KongShell extends StatefulWidget {
  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;

  const KongShell({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  State<KongShell> createState() => _KongShellState();
}

class _KongShellState extends State<KongShell> {
  int _tabIndex = 0;
  bool _loading = true;

  final Map<String, List<WordEntry>> _books = {};
  final Map<String, BookStats> _allStats = {};
  Map<String, WordProgress> _activeProgress = {};
  int _todayReviewed = 0;
  int _streakDays = 0;

  @override
  void initState() {
    super.initState();
    _refreshAll();
  }

  @override
  void didUpdateWidget(covariant KongShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.activeBookId != widget.settings.activeBookId) {
      _refreshAll();
    }
  }

  Future<void> _refreshAll() async {
    setState(() => _loading = true);
    try {
      for (final meta in WordBookMeta.builtIn) {
        final words = await DictService.instance.loadBook(meta.id);
        _books[meta.id] = words;
        _allStats[meta.id] =
            await StorageService.instance.computeBookStats(meta.id, words.length);
      }
      _activeProgress =
          await StorageService.instance.loadBookProgress(widget.settings.activeBookId);
      _todayReviewed = StorageService.instance.getTodayReviewedCount();
      _streakDays = StorageService.instance.getStreakDays();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startSession() async {
    final bookId = widget.settings.activeBookId;
    final words = _books[bookId] ?? await DictService.instance.loadBook(bookId);
    final progress = await StorageService.instance.loadBookProgress(bookId);
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final dueWords = <WordEntry>[];
    final newWords = <WordEntry>[];

    for (final entry in words) {
      final wp = progress[entry.word.toLowerCase()];
      if (wp == null || (wp.reps == 0 && !wp.isMastered)) {
        newWords.add(entry);
      } else if (!wp.isMastered && wp.dueAt <= nowMs) {
        dueWords.add(entry);
      }
    }

    dueWords.shuffle(Random());
    final selected = <WordEntry>[
      ...dueWords.take(widget.settings.dailyNewLimit * 2),
      ...newWords.take(widget.settings.dailyNewLimit),
    ];

    // If user finished everything today, offer a random refresher batch.
    if (selected.isEmpty) {
      final copy = List<WordEntry>.from(words)..shuffle(Random());
      selected.addAll(copy.take(widget.settings.dailyNewLimit));
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          bookId: bookId,
          sessionWords: selected,
          distractorPool: words,
          progressMap: progress,
          settings: widget.settings,
          title: WordBookMeta.byId(bookId).title,
        ),
      ),
    );
    await _refreshAll();
  }

  Future<void> _startCustomQuiz(List<WordEntry> targetWords, String title) async {
    if (targetWords.isEmpty) return;
    final bookId = widget.settings.activeBookId;
    final pool = _books[bookId] ?? await DictService.instance.loadBook(bookId);
    final progress = await StorageService.instance.loadBookProgress(bookId);

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          bookId: bookId,
          sessionWords: targetWords,
          distractorPool: pool,
          progressMap: progress,
          settings: widget.settings,
          title: title,
        ),
      ),
    );
    await _refreshAll();
  }

  Future<void> _openNotebook({required bool wrongOnly}) async {
    final bookId = widget.settings.activeBookId;
    final words = _books[bookId] ?? [];
    final progress = await StorageService.instance.loadBookProgress(bookId);
    final filtered = words.where((e) {
      final wp = progress[e.word.toLowerCase()];
      if (wp == null) return false;
      return wrongOnly ? (wp.wrongCount > 0 && !wp.isMastered) : wp.isFavorite;
    }).toList();

    final title = wrongOnly ? '错词本' : '收藏夹';
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WordListScreen(
          title: title,
          words: filtered,
          accent: widget.settings.accent,
          onStartQuiz: filtered.isEmpty
              ? null
              : () {
                  Navigator.of(context).pop();
                  _startCustomQuiz(filtered, title);
                },
        ),
      ),
    );
  }

  Future<void> _selectBook(String bookId) async {
    if (bookId == widget.settings.activeBookId) {
      setState(() => _tabIndex = 0);
      return;
    }
    widget.onSettingsChanged(widget.settings.copyWith(activeBookId: bookId));
    setState(() => _tabIndex = 0);
  }

  Future<void> _resetCurrentBook() async {
    await StorageService.instance.resetBook(widget.settings.activeBookId);
    await _refreshAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('已重置当前词书进度'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeStats = _allStats[widget.settings.activeBookId] ?? const BookStats();
    final pages = [
      HomeScreen(
        settings: widget.settings,
        stats: activeStats,
        todayReviewed: _todayReviewed,
        streakDays: _streakDays,
        loading: _loading,
        onModeChanged: (mode) =>
            widget.onSettingsChanged(widget.settings.copyWith(studyMode: mode)),
        onStartSession: _startSession,
        onStartWrongReview: () {
          final words = _books[widget.settings.activeBookId] ?? [];
          final wrongWords = words.where((e) {
            final wp = _activeProgress[e.word.toLowerCase()];
            return wp != null && wp.wrongCount > 0 && !wp.isMastered;
          }).toList();
          _startCustomQuiz(wrongWords, '错词巩固');
        },
        onOpenBooks: () => setState(() => _tabIndex = 1),
      ),
      BooksScreen(
        activeBookId: widget.settings.activeBookId,
        allStats: _allStats,
        onSelectBook: _selectBook,
        onOpenWrongList: () => _openNotebook(wrongOnly: true),
        onOpenFavorites: () => _openNotebook(wrongOnly: false),
      ),
      SettingsScreen(
        settings: widget.settings,
        onChanged: widget.onSettingsChanged,
        onResetCurrentBook: _resetCurrentBook,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.spa_outlined),
            selectedIcon: Icon(Icons.spa_rounded),
            label: '今日',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: '词书',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune_rounded),
            label: '设置',
          ),
        ],
      ),
    );
  }
}
