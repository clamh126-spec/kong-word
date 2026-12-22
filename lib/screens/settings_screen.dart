import 'package:material_ui/material_ui.dart';

import '../models/word.dart';
import '../services/tts_service.dart';
import '../theme/kong_theme.dart';

class SettingsScreen extends StatelessWidget {
  final AppSettings settings;
  final ValueChanged<AppSettings> onChanged;
  final VoidCallback onResetCurrentBook;

  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onChanged,
    required this.onResetCurrentBook,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = KongTheme.muted(context);
    final currentBook = WordBookMeta.byId(settings.activeBookId);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(
              '设置',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w500,
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(height: 16),

          _SectionLabel(label: '学习'),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('每日新词上限'),
                  subtitle: Text('${settings.dailyNewLimit} 词 / 天', style: TextStyle(color: muted)),
                  trailing: DropdownButton<int>(
                    value: settings.dailyNewLimit,
                    underline: const SizedBox.shrink(),
                    items: const [10, 20, 30, 50]
                        .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        onChanged(settings.copyWith(dailyNewLimit: v));
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('默认练习模式'),
                  trailing: SegmentedButton<StudyMode>(
                    segments: const [
                      ButtonSegment(value: StudyMode.read, label: Text('看词')),
                      ButtonSegment(value: StudyMode.listen, label: Text('听读')),
                    ],
                    selected: {settings.studyMode},
                    showSelectedIcon: false,
                    onSelectionChanged: (sel) =>
                        onChanged(settings.copyWith(studyMode: sel.first)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          _SectionLabel(label: '听读发音（离线 TTS）'),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('口音'),
                  trailing: SegmentedButton<AccentType>(
                    segments: const [
                      ButtonSegment(value: AccentType.us, label: Text('美音')),
                      ButtonSegment(value: AccentType.uk, label: Text('英音')),
                    ],
                    selected: {settings.accent},
                    showSelectedIcon: false,
                    onSelectionChanged: (sel) {
                      final next = settings.copyWith(accent: sel.first);
                      onChanged(next);
                      TtsService.instance.configure(accent: next.accent, slow: next.slowSpeech);
                      TtsService.instance.speakWord('hello');
                    },
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('自动朗读单词'),
                  subtitle: Text('切换新题时自动播放发音', style: TextStyle(color: muted)),
                  value: settings.autoSpeak,
                  onChanged: (v) => onChanged(settings.copyWith(autoSpeak: v)),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('默认慢速朗读'),
                  subtitle: Text('语速放慢，方便精听与跟读', style: TextStyle(color: muted)),
                  value: settings.slowSpeech,
                  onChanged: (v) {
                    final next = settings.copyWith(slowSpeech: v);
                    onChanged(next);
                    TtsService.instance.configure(accent: next.accent, slow: next.slowSpeech);
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          _SectionLabel(label: '外观'),
          Card(
            child: ListTile(
              title: const Text('主题'),
              trailing: DropdownButton<ThemePreference>(
                value: settings.themePreference,
                underline: const SizedBox.shrink(),
                items: ThemePreference.values
                    .map((tp) => DropdownMenuItem(value: tp, child: Text(tp.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    onChanged(settings.copyWith(themePreference: v));
                  }
                },
              ),
            ),
          ),

          const SizedBox(height: 20),
          _SectionLabel(label: '数据'),
          Card(
            child: ListTile(
              title: Text(
                '重置「${currentBook.title}」进度',
                style: TextStyle(color: KongTheme.wrongColor(context)),
              ),
              subtitle: Text('仅清空当前词书的本地记录', style: TextStyle(color: muted)),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('确认重置？'),
                    content: Text('将清空「${currentBook.title}」的全部复习记录、错词和收藏，此操作不可恢复。'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('取消'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('重置'),
                      ),
                    ],
                  ),
                );
                if (ok == true) onResetCurrentBook();
              },
            ),
          ),

          const SizedBox(height: 28),
          Center(
            child: Text(
              '空 · v1.0.0\n纯离线 · 无广告 · FSRS 间隔重复',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: muted, height: 1.6),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: KongTheme.muted(context),
              letterSpacing: 1.2,
            ),
      ),
    );
  }
}
