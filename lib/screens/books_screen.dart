import 'package:material_ui/material_ui.dart';

import '../models/word.dart';
import '../services/tts_service.dart';
import '../theme/kong_theme.dart';

class BooksScreen extends StatelessWidget {
  final String activeBookId;
  final Map<String, BookStats> allStats;
  final ValueChanged<String> onSelectBook;
  final VoidCallback onOpenWrongList;
  final VoidCallback onOpenFavorites;

  const BooksScreen({
    super.key,
    required this.activeBookId,
    required this.allStats,
    required this.onSelectBook,
    required this.onOpenWrongList,
    required this.onOpenFavorites,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = KongTheme.muted(context);
    final activeStats = allStats[activeBookId] ?? const BookStats();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(
              '词书',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w500,
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Quick notebooks for current book
          Row(
            children: [
              Expanded(
                child: _NotebookTile(
                  icon: Icons.error_outline_rounded,
                  title: '错词本',
                  count: activeStats.wrongCount,
                  onTap: onOpenWrongList,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NotebookTile(
                  icon: Icons.bookmark_border_rounded,
                  title: '收藏夹',
                  count: activeStats.favoriteCount,
                  onTap: onOpenFavorites,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '内置词库',
              style: theme.textTheme.bodySmall?.copyWith(
                color: muted,
                letterSpacing: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 10),

          ...WordBookMeta.builtIn.map((book) {
            final selected = book.id == activeBookId;
            final st = allStats[book.id] ?? const BookStats();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () => onSelectBook(book.id),
                borderRadius: BorderRadius.circular(18),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected ? theme.colorScheme.primary : theme.dividerColor,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            book.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          if (selected)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '当前',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        book.subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(color: muted),
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: st.progress,
                          minHeight: 4,
                          backgroundColor: KongTheme.surfaceAlt(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '已学 ${st.learnedCount} / ${st.totalWords} 词',
                            style: theme.textTheme.bodySmall?.copyWith(color: muted),
                          ),
                          if (st.dueCount > 0)
                            Text(
                              '待复习 ${st.dueCount}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _NotebookTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  final VoidCallback onTap;

  const _NotebookTile({
    required this.icon,
    required this.title,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = KongTheme.muted(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: KongTheme.surfaceAlt(context),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            Text(
              '$count',
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

class WordListScreen extends StatelessWidget {
  final String title;
  final List<WordEntry> words;
  final AccentType accent;
  final VoidCallback? onStartQuiz;

  const WordListScreen({
    super.key,
    required this.title,
    required this.words,
    required this.accent,
    this.onStartQuiz,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = KongTheme.muted(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('$title（${words.length}）'),
        actions: [
          if (words.isNotEmpty && onStartQuiz != null)
            TextButton(
              onPressed: onStartQuiz,
              child: const Text('四选一'),
            ),
        ],
      ),
      body: words.isEmpty
          ? Center(
              child: Text(
                '暂无单词',
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              itemCount: words.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, idx) {
                final entry = words[idx];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  title: Row(
                    children: [
                      Text(
                        entry.word,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          entry.phoneFor(accent),
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(color: muted),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        entry.meaning,
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (entry.sentence.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          entry.sentence,
                          style: theme.textTheme.bodySmall?.copyWith(color: muted),
                        ),
                      ],
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.volume_up_rounded, size: 20),
                    onPressed: () => TtsService.instance.speakWord(entry.word),
                  ),
                );
              },
            ),
    );
  }
}
