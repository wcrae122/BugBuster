import Observation
import Foundation

/// 遊戲的唯一狀態來源。計時、生成、過期、計分與音效全部集中在這裡，View 只負責呈現。
@MainActor
@Observable
final class GameState {
    // MARK: - Observable state

    private(set) var phase: GamePhase = .ready
    private(set) var holes: [Hole] = (0..<GameConfig.gridSize).map { Hole(id: $0) }
    private(set) var score = 0
    private(set) var combo = 0
    private(set) var timeLeft = 60
    private(set) var lastGain: Int = 0          // 供 UI 顯示 +50 / -30 動畫
    private(set) var isNewRecord = false

    /// 每次分數事件（命中、金色、炸彈）都會遞增，讓 UI 即使連續兩次得到相同分數也能重新播放動畫。
    private(set) var lastGainToken = 0

    var isPlayingCover = false                  // GameView 的 fullScreenCover
    var showResult = false                      // ResultView 的 sheet

    var multiplier: Int { GameConfig.multiplier(forCombo: combo) }

    // MARK: - Injected dependencies & private runtime state

    @ObservationIgnored private var gameTask: Task<Void, Never>?
    @ObservationIgnored private var totalDuration = 60
    @ObservationIgnored var settings: SettingsStore?   // 由 App 注入
    @ObservationIgnored var scores: ScoreStore?        // 由 App 注入

    @ObservationIgnored private var elapsed: TimeInterval = 0
    @ObservationIgnored private var secondAccumulator: TimeInterval = 0
    @ObservationIgnored private var spawnAccumulator: TimeInterval = 0
    @ObservationIgnored private var lastTick: Date?
    @ObservationIgnored private var pausedAt: Date?

    // MARK: - Game flow

    /// 從設定讀取時長、重置所有數值，開啟 GameView 並啟動遊戲迴圈。
    func startGame() {
        gameTask?.cancel()
        gameTask = nil

        let duration = settings?.duration ?? 60
        totalDuration = max(1, duration)

        holes = (0..<GameConfig.gridSize).map { Hole(id: $0) }
        score = 0
        combo = 0
        timeLeft = totalDuration
        lastGain = 0
        isNewRecord = false

        elapsed = 0
        secondAccumulator = 0
        spawnAccumulator = 0
        lastTick = nil
        pausedAt = nil

        phase = .playing
        isPlayingCover = true
        showResult = false

        // 開局立刻先放一隻，讓玩家不用等第一個生成間隔。
        spawn(progress: 0)
        startGameLoop()
        AudioService.shared.playBGM()
    }

    /// 從結算畫面直接再玩一次，不需要回到首頁。
    func replay() {
        showResult = false
        startGame()
    }

    /// 離開遊戲、停止計時與 BGM，回到首頁。
    func quitToHome() {
        gameTask?.cancel()
        gameTask = nil
        AudioService.shared.stopBGM()

        showResult = false
        isPlayingCover = false
        phase = .ready
        pausedAt = nil
        lastTick = nil
        clearAllHoles()
    }

    /// 暫停：取消計時 Task，保留 timeLeft 與每個洞口的剩餘時間。
    func pause() {
        guard phase == .playing else { return }

        gameTask?.cancel()
        gameTask = nil
        phase = .paused
        pausedAt = Date()
        lastTick = nil
        AudioService.shared.pauseBGM()
    }

    /// 繼續：把每個洞口的到期時間往後延「暫停的長度」，再重新啟動迴圈。
    func resume() {
        guard phase == .paused else { return }

        let now = Date()
        let pausedDuration = pausedAt.map { max(0, now.timeIntervalSince($0)) } ?? 0
        if pausedDuration > 0 {
            for index in holes.indices {
                if let expireAt = holes[index].expireAt {
                    holes[index].expireAt = expireAt.addingTimeInterval(pausedDuration)
                }
            }
        }

        pausedAt = nil
        phase = .playing
        startGameLoop()
        AudioService.shared.resumeBGM()
    }

    // MARK: - Player input

    /// 玩家點擊某個洞口：依內容計分、扣分、更新連擊、清空洞口並播放音效。
    func tap(hole index: Int) {
        guard phase == .playing, holes.indices.contains(index) else { return }

        let content = holes[index].content
        guard content != .empty else { return }

        // 先清空洞口，避免同一次點擊被重複計算。
        holes[index].content = .empty
        holes[index].expireAt = nil

        switch content {
        case .bug:
            let gain = GameConfig.bugPoints * multiplier
            score += gain
            combo += 1
            lastGain = gain
            AudioService.shared.play(.hit)

        case .goldenBug:
            let gain = GameConfig.goldenPoints * multiplier
            score += gain
            combo += 1
            lastGain = gain
            AudioService.shared.play(.golden)

        case .bomb:
            score = max(0, score - GameConfig.bombPenalty)
            combo = 0
            lastGain = -GameConfig.bombPenalty
            AudioService.shared.play(.bomb)

        case .empty:
            return
        }

        lastGainToken &+= 1
    }

    // MARK: - Game loop

    /// 每 0.1 秒 tick 一次；依真實經過時間累計整秒、生成與過期，時間到就結算。
    private func gameLoop() async {
        while !Task.isCancelled {
            do {
                try await Task.sleep(nanoseconds: UInt64(GameConfig.tickInterval * 1_000_000_000))
            } catch {
                return
            }

            guard !Task.isCancelled, phase == .playing else { return }

            let now = Date()
            // 夾住單次 delta，避免系統卡頓或切到背景後一次扣掉好幾秒。
            let delta = min(max(now.timeIntervalSince(lastTick ?? now), 0), 0.5)
            lastTick = now
            tick(delta: delta)
        }
    }

    private func tick(delta: TimeInterval) {
        elapsed += delta
        secondAccumulator += delta
        spawnAccumulator += delta

        // 每滿一秒扣一秒；時間到立刻結算。
        while secondAccumulator >= 1.0 - 1e-9 {
            secondAccumulator = max(0, secondAccumulator - 1.0)
            timeLeft = max(0, timeLeft - 1)
            if timeLeft == 0 {
                finish()
                return
            }
        }

        let progress = min(max(elapsed / Double(totalDuration), 0), 1)

        if spawnAccumulator >= GameConfig.spawnInterval(progress: progress) {
            spawn(progress: progress)
            spawnAccumulator = 0
        }

        expireHoles()
    }

    /// 隨機挑一個空洞口，依 70% / 10% / 20% 機率生成內容並設定到期時間。
    private func spawn(progress: Double) {
        let emptyIndices = holes.indices.filter { holes[$0].content == .empty }
        guard let index = emptyIndices.randomElement() else { return }

        let roll = Double.random(in: 0..<1)
        let content: HoleContent
        if roll < GameConfig.bugProbability {
            content = .bug
        } else if roll < GameConfig.bugProbability + GameConfig.goldenProbability {
            content = .goldenBug
        } else {
            content = .bomb
        }

        let duration = GameConfig.stayDuration(progress: progress, for: content)
        holes[index].content = content
        holes[index].expireAt = Date().addingTimeInterval(duration)
    }

    /// 清空所有已到期的洞口；Bug / 金色 Bug 過期會歸零連擊，炸彈過期不處罰。
    private func expireHoles() {
        let now = Date()

        for index in holes.indices {
            guard let expireAt = holes[index].expireAt, expireAt <= now else { continue }

            let expiredContent = holes[index].content
            holes[index].content = .empty
            holes[index].expireAt = nil

            if expiredContent == .bug || expiredContent == .goldenBug {
                combo = 0
            }
        }
    }

    /// 時間到：寫入排行榜、判斷是否破紀錄、停止 BGM、播放結束音效並彈出結算 sheet。
    private func finish() {
        guard phase == .playing else { return }

        gameTask?.cancel()
        gameTask = nil
        phase = .gameOver
        timeLeft = 0
        pausedAt = nil
        lastTick = nil
        clearAllHoles()

        let previousBest = scores?.best ?? 0
        scores?.add(score)
        isNewRecord = score > previousBest && score > 0

        AudioService.shared.stopBGM()
        AudioService.shared.play(.gameover)
        showResult = true
    }

    private func startGameLoop() {
        gameTask?.cancel()
        lastTick = Date()
        gameTask = Task { [weak self] in
            guard let self else { return }
            await self.gameLoop()
        }
    }

    private func clearAllHoles() {
        for index in holes.indices {
            holes[index].content = .empty
            holes[index].expireAt = nil
        }
    }
}

extension GameState {
    /// 單元測試與 Preview 專用：直接指定某個洞口的內容。
    func _setHoleForTesting(index: Int, content: HoleContent, expireAt: Date? = nil) {
        guard holes.indices.contains(index) else { return }
        holes[index].content = content
        holes[index].expireAt = expireAt
    }

    /// 單元測試專用：立刻執行一次過期檢查。
    func _expireHolesForTesting() {
        expireHoles()
    }

    /// Preview 專用：直接載入指定的畫面狀態（不啟動計時 Task）。
    func _loadPreviewState(score: Int, combo: Int, timeLeft: Int, isPlaying: Bool) {
        self.score = score
        self.combo = combo
        self.timeLeft = timeLeft
        phase = .playing
        isPlayingCover = isPlaying
        isNewRecord = false
    }

    /// Preview / 測試專用：立刻結束目前這局，產生結算畫面。
    func _finishForTesting() {
        finish()
    }
}
