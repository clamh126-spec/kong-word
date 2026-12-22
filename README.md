# 空（Kong Word）

简洁、纯离线、零广告的 Flutter 背英语单词 Android 应用。

## 下载安装

点击直接下载原版安装包：[app-release.apk](https://github.com/clamh126-spec/kong-word/raw/main/dist/app-release.apk)（通用架构全功能原件，约 49 MB）。

## 主要功能

- **极简三页**：`今日` / `词书` / `设置`，宣纸浅色与墨石深色主题（默认跟随系统）。
- **听读训练 + 四选一**：支持 **看词选义** 与 **听音选义**（先隐藏拼写、听发音选义后揭示单词与音标）。
- **离线发音**：调用手机系统离线 TTS，支持 **美音 / 英音**、**正常 / 慢速朗读**，答题后可点击朗读英文例句。
- **FSRS 间隔重复**：基于简化版 FSRS 算法自动安排下次复习时间，答错自动进入错词本并在本轮稍后巩固。
- **本地存储**：使用 SQLite + SharedPreferences 保存全部学习进度与打卡记录，无需登录或联网。

## 内置离线词库（11,683 词）

| 词书 | 词数 | 说明 |
| :--- | ---: | :--- |
| 雅思核心 | 3,575 | IELTS 高频词汇（3,430 条带例句） |
| 四级词汇 | 2,607 | CET-4 大学英语四级（2,577 条带例句） |
| 六级词汇 | 2,345 | CET-6 大学英语六级（2,319 条带例句） |
| 日常交流 | 3,156 | 朗文交际高频 3000 词（1,562 条带例句） |

词库数据整理自开源仓库 [kajweb/dict](https://github.com/kajweb/dict) 与 [RealKai42/qwerty-learner](https://github.com/RealKai42/qwerty-learner)。

## 本地构建

```bash
flutter pub get
flutter test
flutter build apk --release
```
