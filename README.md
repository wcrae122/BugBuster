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

- 預設 60 秒（可於設定改為 30 / 90 秒）。遊戲板固定為 5×5 共 25 個位置，開局先解鎖置中的 3×3 共 9 個洞口，外圈 16 格為預留位置。
- 遊戲進行中每隔 8～11 秒，會隨機解鎖一個新增位置（最多 16 個），並在該位置生成內容。
- 🐛 Bug +10（機率 70%）、🌟 金色 Bug +50（機率 10%，停留較短）、💣 炸彈 −30 並歸零連擊（機率 20%，過期不算漏掉）。
- 🧹 除蟲掃帚：打倒 Bug / 金色 Bug 時有機率掉落（12% / 25%），只會在已有新增洞口時掉落；點擊會隨機清除 1 個新增洞口，被掃掉的內容不計分、不扣分、不影響連擊。掃帚過期不會處罰。
- 連擊無上限：每正確命中一次 +1 連擊，倍率 = combo / 3 + 1（×1、×2、×3、×4…沒有上限）；實際得分 = 基本分 × 倍率；分數最低為 0。
- 點錯炸彈，或 Bug / 金色 Bug 過期未點，連擊歸零。
- 難度隨時間線性提高：生成間隔 0.9s → 0.4s；停留時間 1.4s → 0.6s（金色再 ×0.7）。
- 命中特效：一般 Bug 濺出綠色汁液、金色 Bug 星星爆炸、炸彈火焰爆炸與畫面震動、掃帚為青色閃光。
- 視覺：標題頁以 FreeSVG（CC0）的花園昆蟲設計元素作為淡色背景，並保留蟲蟲 emoji 擺動動畫；遊戲頁以花園場景插圖作為背景，維持文字與洞口的高對比。

## 遊戲畫面

以下為 iPhone 18 Pro 模擬器的實際截圖（`docs/screenshots/`）：

| 首頁 | 遊戲進行中 | 連擊與道具展示 |
|---|---|---|
| <img src="docs/screenshots/home.png" width="240"> | <img src="docs/screenshots/game-live.png" width="240"> | <img src="docs/screenshots/game-combo.png" width="240"> |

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

涵蓋：無上限連擊倍率（0/3/6/9/12）、分數不低於 0、炸彈歸零連擊、暫停後倒數凍結、ScoreStore 前 10 名排序與持久化、設定驗證、難度線性公式、新增洞口解鎖、掃帚清除新增洞口與過期不處罰。

## 素材與授權

見 [CREDITS.md](CREDITS.md)。音效、背景音樂與花園插圖皆為 CC0 授權。

## 授權

本專案程式碼僅供課程作業與學習使用。
