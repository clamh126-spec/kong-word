import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/word.dart';
import '../services/dict_service.dart';
import '../services/fsrs_scheduler.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';
import '../theme/kong_theme.dart';

class QuizScreen extends StatefulWidget {
  final String bookId;
  final List<WordEntry> sessionWords;
  final List<WordEntry> distractorPool;
  final Map<String, WordProgress> progressMap;
  final AppSettings settings;
  final String title;

  const QuizScreen({
    super.key,
    required this.bookId,
    required this.sessionWords,
    required this.distractorPool,
    required this.progressMap,
    required this.settings,
    required this.title,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late List<WordEntry> _queue;
  late StudyMode _mode;
  late Map<String, WordProgress> _progress;

  int _currentIndex = 0;
  int _completedInitial = 0;
  int _firstTryCorrect = 0;
  int _totalAnswered = 0;
  final Set<String> _requeuedWords = {};

  QuizQuestion? _question;
  int? _selectedIndex;
  String? _intervalHint;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _queue = List<WordEntry>.from(widget.sessionWords);
    _mode = widget.settings.studyMode;
    _progress = Map<String, WordProgress>.from(widget.progressMap);
    _loadCurrentQuestion();
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  WordEntry? get _currentWord =>
      (_currentIndex < _queue.length) ? _queue[_currentIndex] : null;

  WordProgress _progressFor(WordEntry entry) {
    final key = entry.word.toLowerCase();
    return _progress[key] ?? WordProgress(bookId: widget.bookId, word: entry.word);
  }

  void _loadCurrentQuestion() {
    final entry = _currentWord;
    if (entry == null) {
      setState(() {
        _finished = true;
        _question = null;
      });
      return;
    }

    final q = DictService.instance.buildQuestion(entry, widget.distractorPool);
    setState(() {
      _question = q;
      _selectedIndex = null;
      _intervalHint = null;
    });

    if (widget.settings.autoSpeak || _mode == StudyMode.listen) {
      Future.microtask(() => TtsService.instance.speakWord(entry.word));
    }
  }

  Future<void> _selectOption(int index) async {
    final q = _question;
    if (q == null || _selectedIndex != null) return;

    final isCorrect = index == q.correctIndex;
    final entry = q.target;
    final key = entry.word.toLowerCase();
    final cur = _progressFor(entry);
    final updated = FsrsScheduler.schedule(
      current: cur,
      rating: isCorrect ? FsrsRating.good : FsrsRating.again,
    );

    HapticFeedback.lightImpact();
    _progress[key] = updated;
    await StorageService.instance.upsertProgress(updated);
    await StorageService.instance.recordStudyActivity();

    _totalAnswered++;
    if (isCorrect) {
      _firstTryCorrect++;
      if (!_requeuedWords.contains(key)) {
        _completedInitial++;
      }
    } else {
      // Re-insert once near the end of this session to reinforce memory.
      if (!_requeuedWords.contains(key)) {
        _requeuedWords.add(key);
        final insertAt = (_currentIndex + 3).clamp(0, _queue.length);
        _queue.insert(insertAt, entry);
      }
    }

    if (!mounted) return;
    setState(() {
      _selectedIndex = index;
      _intervalHint = FsrsScheduler.formatInterval(updated.dueAt);
    });

    // In listening mode, speak word again slightly after answering if wrong
    if (!isCorrect) {
      TtsService.instance.speakWord(entry.word, slowOverride: true);
    }
  }

  void _nextQuestion() {
    if (_currentIndex + 1 >= _queue.length) {
      setState(() {
        _finished = true;
      });
      return;
    }
    _currentIndex++;
    _loadCurrentQuestion();
  }

  Future<void> _toggleFavorite() async {
    final entry = _currentWord;
    if (entry == null) return;
    final key = entry.word.toLowerCase();
    final cur = _progressFor(entry);
    final next = cur.copyWith(isFavorite: !cur.isFavorite);
    _progress[key] = next;
    await StorageService.instance.upsertProgress(next);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _markMastered() async {
    final entry = _currentWord;
    if (entry == null) return;
    final key = entry.word.toLowerCase();
    final cur = _progressFor(entry);
    final next = cur.copyWith(
      isMastered: true,
      reps: cur.reps == 0 ? 1 : cur.reps,
      lastReviewedAt: DateTime.now().millisecondsSinceEpoch,
    );
    _progress[key] = next;
    await StorageService.instance.upsertProgress(next);
    await StorageService.instance.recordStudyActivity();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已标熟：${entry.word}'),
        duration: const Duration(milliseconds: 900),
        behavior: SnackBarBehavior.floating,
      ),
    );
    _nextQuestion();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = KongTheme.muted(context);

    if (_finished) {
      return _buildFinishView(context);
    }

    final q = _question;
    final entry = _currentWord;
    if (q == null || entry == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final wp = _progressFor(entry);
    final answered = _selectedIndex != null;
    final progressValue =
        _queue.isEmpty ? 0.0 : ((_currentIndex + (answered ? 1 : 0)) / _queue.length).clamp(0.0, 1.0);
    final hideWord = _mode == StudyMode.listen && !answered;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${_currentIndex + 1} / ${_queue.length}',
          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
        ),
        actions: [
          IconButton(
            tooltip: _mode == StudyMode.listen ? '切换到看词' : '切换到听音',
            icon: Icon(
              _mode == StudyMode.listen
                  ? Icons.headphones_rounded
                  : Icons.menu_book_rounded,
              size: 20,
            ),
            onPressed: () {
              setState(() {
                _mode = _mode == StudyMode.read ? StudyMode.listen : StudyMode.read;
              });
              if (_mode == StudyMode.listen) {
                TtsService.instance.speakWord(entry.word);
              }
            },
          ),
          IconButton(
            tooltip: wp.isFavorite ? '取消收藏' : '收藏',
            icon: Icon(
              wp.isFavorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              size: 21,
            ),
            onPressed: _toggleFavorite,
          ),
          IconButton(
            tooltip: '标为已掌握',
            icon: const Icon(Icons.check_circle_outline_rounded, size: 21),
            onPressed: _markMastered,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(
            value: progressValue,
            minHeight: 2.5,
            backgroundColor: KongTheme.surfaceAlt(context),
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Prompt Area
              Expanded(
                flex: 5,
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hideWord) ...[
                          InkWell(
                            onTap: () => TtsService.instance.speakWord(entry.word),
                            borderRadius: BorderRadius.circular(56),
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                              ),
                              child: Icon(
                                Icons.volume_up_rounded,
                                size: 42,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '听发音，选出正确释义',
                            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                          ),
                        ] else ...[
                          SelectableText(
                            entry.word,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                            ),
                          ),
                          if (entry.phoneFor(widget.settings.accent).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              entry.phoneFor(widget.settings.accent),
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: muted,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ],
                        const SizedBox(height: 16),
                        // Audio controls (normal & slow for listening practice)
                        Wrap(
                          spacing: 10,
                          alignment: WrapAlignment.center,
                          children: [
                            _AudioChip(
                              icon: Icons.volume_up_rounded,
                              label: widget.settings.accent == AccentType.us ? '美音' : '英音',
                              onTap: () => TtsService.instance.speakWord(
                                entry.word,
                                slowOverride: false,
                              ),
                            ),
                            _AudioChip(
                              icon: Icons.slow_motion_video_rounded,
                              label: '慢速',
                              onTap: () => TtsService.instance.speakWord(
                                entry.word,
                                slowOverride: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Example sentence revealed after answering
              if (answered && entry.sentence.isNotEmpty) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: KongTheme.surfaceAlt(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              entry.sentence,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () => TtsService.instance.speakSentence(entry.sentence),
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.volume_up_rounded,
                                size: 20,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (entry.sentenceZh.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          entry.sentenceZh,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              // 4 Choice Options
              ...List.generate(q.options.length, (idx) {
                final text = q.options[idx];
                final isSelected = _selectedIndex == idx;
                final isCorrect = idx == q.correctIndex;

                Color bg = theme.colorScheme.surface;
                Color border = theme.dividerColor;
                Color textColor = theme.colorScheme.onSurface;
                IconData? trailingIcon;

                if (answered) {
                  if (isCorrect) {
                    final c = KongTheme.correctColor(context);
                    bg = c.withValues(alpha: 0.12);
                    border = c;
                    textColor = c;
                    trailingIcon = Icons.check_rounded;
                  } else if (isSelected) {
                    final w = KongTheme.wrongColor(context);
                    bg = w.withValues(alpha: 0.12);
                    border = w;
                    textColor = w;
                    trailingIcon = Icons.close_rounded;
                  } else {
                    textColor = muted.withValues(alpha: 0.7);
                  }
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: answered ? null : () => _selectOption(idx),
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: border, width: answered && (isCorrect || isSelected) ? 1.4 : 1),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              text,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: textColor,
                                fontWeight: (answered && isCorrect) ? FontWeight.w600 : FontWeight.w400,
                                height: 1.3,
                              ),
                            ),
                          ),
                          if (trailingIcon != null) ...[
                            const SizedBox(width: 8),
                            Icon(trailingIcon, color: textColor, size: 20),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),

              // Footer next action
              if (answered) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (_intervalHint != null)
                      Text(
                        _intervalHint!,
                        style: theme.textTheme.bodySmall?.copyWith(color: muted),
                      ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: _nextQuestion,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text(_currentIndex + 1 >= _queue.length ? '完成' : '下一词'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else
                const SizedBox(height: 44),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinishView(BuildContext context) {
    final theme = Theme.of(context);
    final muted = KongTheme.muted(context);
    final accuracy = _totalAnswered == 0
        ? 100
        : ((_firstTryCorrect / _totalAnswered) * 100).round();

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: KongTheme.correctColor(context).withValues(alpha: 0.14),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 36,
                    color: KongTheme.correctColor(context),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                '本轮完成',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w500,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '共答题 $_totalAnswered 次 · 正确率 $accuracy%',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
              if (_completedInitial > 0) ...[
                const SizedBox(height: 4),
                Text(
                  '已巩固 $_completedInitial 个单词',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('返回今日'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _AudioChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _AudioChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
