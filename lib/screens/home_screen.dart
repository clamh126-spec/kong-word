import 'package:material_ui/material_ui.dart';

import '../models/word.dart';
import '../theme/kong_theme.dart';

class HomeScreen extends StatelessWidget {
  final AppSettings settings;
  final BookStats stats;
  final int todayReviewed;
  final int streakDays;
  final bool loading;
  final ValueChanged<StudyMode> onModeChanged;
  final VoidCallback onStartSession;
  final VoidCallback onStartWrongReview;
  final VoidCallback onOpenBooks;

  const HomeScreen({
    super.key,
    required this.settings,
    required this.stats,
    required this.todayReviewed,
    required this.streakDays,
    required this.loading,
    required this.onModeChanged,
    required this.onStartSession,
    required this.onStartWrongReview,
    required this.onOpenBooks,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = KongTheme.muted(context);
    final book = WordBookMeta.byId(settings.activeBookId);
    final remainingNew = (stats.totalWords - stats.learnedCount).clamp(0, settings.dailyNewLimit);
    final taskTotal = stats.dueCount + remainingNew;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top bar
            Row(
              children: [
                Text(
                  '空',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    letterSpacing: 4,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: onOpenBooks,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: KongTheme.surfaceAlt(context),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          book.title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: muted),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const Spacer(flex: 2),

            // Center minimal overview card
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                child: loading
                    ? const SizedBox(
                        height: 150,
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : Column(
                        children: [
                          Text(
                            '今日待学',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: muted,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '$taskTotal',
                            style: theme.textTheme.displayLarge?.copyWith(
                              fontWeight: FontWeight.w300,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 24),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: stats.progress,
                              minHeight: 5,
                              backgroundColor: KongTheme.surfaceAlt(context),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '已学 ${stats.learnedCount} / ${stats.totalWords}',
                                style: theme.textTheme.bodySmall?.copyWith(color: muted),
                              ),
                              Text(
                                '连续 $streakDays 天',
                                style: theme.textTheme.bodySmall?.copyWith(color: muted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          const Divider(height: 1),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _MetricItem(label: '新词', value: '$remainingNew'),
                              _MetricItem(label: '复习', value: '${stats.dueCount}'),
                              _MetricItem(label: '今日完成', value: '$todayReviewed'),
                            ],
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 24),

            // Study mode switcher: Read vs Listen
            Center(
              child: SegmentedButton<StudyMode>(
                segments: const [
                  ButtonSegment<StudyMode>(
                    value: StudyMode.read,
                    icon: Icon(Icons.menu_book_rounded, size: 18),
                    label: Text('看词选义'),
                  ),
                  ButtonSegment<StudyMode>(
                    value: StudyMode.listen,
                    icon: Icon(Icons.headphones_rounded, size: 18),
                    label: Text('听音选义'),
                  ),
                ],
                selected: {settings.studyMode},
                onSelectionChanged: (sel) => onModeChanged(sel.first),
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.comfortable,
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  ),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),

            const Spacer(flex: 3),

            // Primary action
            FilledButton(
              onPressed: loading ? null : onStartSession,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: Text(
                stats.dueCount == 0 && remainingNew == 0 ? '再来一组练习' : '开始学习',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.5,
                ),
              ),
            ),

            if (stats.wrongCount > 0) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: loading ? null : onStartWrongReview,
                child: Text(
                  '错词巩固（${stats.wrongCount}）',
                  style: TextStyle(color: muted, fontWeight: FontWeight.w400),
                ),
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String label;
  final String value;

  const _MetricItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: KongTheme.muted(context),
          ),
        ),
      ],
    );
  }
}
