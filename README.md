# BugBuster｜Bug 殲滅戰

一款以 SwiftUI 製作的 3×3 打地鼠小遊戲，用於大學課程作業。

## 環境

- Xcode 15+、iOS 17+、Swift 5.9+
- 純 SwiftUI，不使用第三方套件
- 狀態管理採用 Observation framework（`@Observable`）

## 開啟專案

```bash
open BugBuster.xcodeproj
```

若修改了 `project.yml`，可用 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 重新產生專案：

```bash
xcodegen generate --spec project.yml
```

## 遊戲規則

- 3×3 洞口，預設 60 秒（可於設定改為 30 / 90 秒）。
- 🐛 Bug +10（機率 70%）、🌟 金色 Bug +50（機率 10%，停留較短）、💣 炸彈 −30 並歸零連擊（機率 20%，過期不算漏掉）。
- 連擊倍率 = min(combo / 3 + 1, 3)；實際得分 = 基本分 × 倍率；分數最低為 0。
- 點錯炸彈，或 Bug / 金色 Bug 過期未點，連擊歸零。
- 難度隨時間線性提高：生成間隔 0.9s → 0.4s；停留時間 1.4s → 0.6s（金色再 ×0.7）。

## 架構

```
BugBuster/
├─ BugBusterApp.swift
├─ Models/      GamePhase, Hole, GameConfig, ScoreRecord
├─ State/       GameState（核心邏輯）, SettingsStore, ScoreStore
├─ Services/    AudioService（AVFoundation）
├─ Views/       HomeView, GameView, GameBoardView, HoleView, HUDView,
│               ResultView, SettingsView, TutorialView, LeaderboardView
└─ Resources/   bgm.mp3, hit.wav, golden.wav, bomb.wav, gameover.wav, Assets
BugBusterTests/ XCTest 單元測試
```

- **狀態**：`GameState` 是唯一的狀態來源，計時、生成、過期、計分全在此，View 不含計時邏輯。
- **注入**：`BugBusterApp` 以 `.environment()` 注入，View 以 `@Environment(Type.self)` 讀取。
- **頁面**：首頁為根畫面；遊戲用 `fullScreenCover`；結算、教學、設定、排行榜皆用 `sheet`。
- **計時**：`gameLoop` 以 `Task.sleep` 每 0.1 秒 tick；暫停會取消 Task，並把洞口到期時間順延暫停長度。

## 測試

```bash
xcodebuild test -scheme BugBuster -destination 'platform=iOS Simulator,name=iPhone 17'
```

涵蓋：連擊倍率（0/3/6/9）、分數不低於 0、炸彈歸零連擊、暫停後倒數凍結、ScoreStore 前 10 名排序與持久化、設定驗證、難度線性公式。

## 素材與授權

見 [CREDITS.md](CREDITS.md)。音效與背景音樂皆為 CC0 授權。

## 授權

本專案程式碼僅供課程作業與學習使用。
