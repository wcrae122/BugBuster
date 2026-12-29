import Observation
import Foundation

/// 給 UI 顯示的短暫提示（新洞口出現、掃帚生效）。
struct GameAnnouncement: Identifiable, Equatable {
    enum Kind: Equatable {
        case newHole
        case item
    }

    let id = UUID()
    let text: String
    let kind: Kind
}

/// 最近一次點擊事件，供命中特效與畫面震動使用。
struct HitEvent: Identifiable, Equatable {
    enum Kind: Equatable {
        case bug
        case goldenBug
        case bomb
        case item
    }

    let id = UUID()
    let kind: Kind
    let holeIndex: Int
    let points: Int
}

/// 遊戲的唯一狀態來源。計時、生成、過期、計分、道具與音效全部集中在這裡，View 只負責呈現。
@MainActor
@Observable
final class GameState {
    // MARK: - Observable state

    private(set) var phase: GamePhase = .ready
    private(set) var holes: [Hole] = GameState.makeInitialHoles()
    private(set) var score = 0
    private(set) var combo = 0
    private(set) var timeLeft = 60
    private(set) var lastGain: Int = 0          // 供 UI 顯示 +50 / -30 動畫
    private(set) var isNewRecord = false
    private(set) var announcement: GameAnnouncement?
    private(set) var lastHit: HitEvent?

    /// 每次分數事件（命中、金色、炸彈）都會遞增，讓 UI 即使連續兩次得到相同分數也能重新播放動畫。
    private(set) var lastGainToken = 0

    var isPlayingCover = false                  // GameView 的 fullScreenCover
    var showResult = false                      // ResultView 的 sheet

    /// 連擊倍率無上限：每 3 連擊 +1 倍。
    var multiplier: Int { GameConfig.multiplier(forCombo: combo) }

    /// 目前已解鎖的洞口數量（初始 9 個，最多 25 個）。
    var unlockedHoleCount: Int {
        holes.reduce(0) { $0 + ($1.isUnlocked ? 1 : 0) }
    }

    /// 目前由遊戲進程新增、且尚未被掃帚清除的位置數量（最多 16 個）。
    var addedHoleCount: Int {
        max(0, unlockedHoleCount - GameConfig.initialHoleCount)
    }

    // MARK: - Injected dependencies & private runtime state

    @ObservationIgnored private var gameTask: Task<Void, Never>?
    @ObservationIgnored private var totalDuration = 60
    @ObservationIgnored var settings: SettingsStore?   // 由 App 注入
    @ObservationIgnored var scores: ScoreStore?        // 由 App 注入

    @ObservationIgnored private var elapsed: TimeInterval = 0
    @ObservationIgnored private var secondAccumulator: TimeInterval = 0
    @ObservationIgnored private var spawnAccumulator: TimeInterval = 0
    @ObservationIgnored private var extraHoleAccumulator: TimeInterval = 0
    @ObservationIgnored private var nextExtraHoleDelay: TimeInterval = 8
    @ObservationIgnored private var lastTick: Date?
    @ObservationIgnored private var pausedAt: Date?

    // MARK: - Board setup

    /// 5×5 版面：中央 3×3（9 格）一開始就解鎖，外圈 16 格為預留位置。
    static func makeInitialHoles() -> [Hole] {
        (0..<GameConfig.totalSlots).map { index in
            Hole(id: index, isUnlocked: GameConfig.initialUnlockedIndices.contains(index))
        }
    }

    // MARK: - Game flow

    /// 從設定讀取時長、重置所有數值，開啟 GameView 並啟動遊戲迴圈。
    func startGame() {
        gameTask?.cancel()
        gameTask = nil

        let duration = settings?.duration ?? 60
        totalDuration = max(1, duration)

        holes = Self.makeInitialHoles()
        score = 0
        combo = 0
        timeLeft = totalDuration
        lastGain = 0
        isNewRecord = false
        announcement = nil
        lastHit = nil

        elapsed = 0
        secondAccumulator = 0
        spawnAccumulator = 0
        extraHoleAccumulator = 0
        nextExtraHoleDelay = Double.random(in: GameConfig.extraHoleDelayRange)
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
        holes = Self.makeInitialHoles()
        announcement = nil
        lastHit = nil
    }

    /// 暫停：取消計時 Task，保留 timeLeft、每個洞口的剩餘時間與新增洞口的排程。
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

    /// 玩家點擊某個位置：依內容計分、扣分、更新連擊、清空洞口並播放音效。
    func tap(hole index: Int) {
        guard phase == .playing, holes.indices.contains(index), holes[index].isUnlocked else { return }

        let content = holes[index].content
        guard content != .empty else { return }

        let tappedItem = holes[index].item

        // 先清空洞口，避免同一次點擊被重複計算。
        holes[index].content = .empty
        holes[index].expireAt = nil
        holes[index].item = nil

        var didChangeScore = false

        switch content {
        case .bug:
            let gain = GameConfig.bugPoints * multiplier
            score += gain
            combo += 1
            lastGain = gain
            didChangeScore = true
            lastHit = HitEvent(kind: .bug, holeIndex: index, points: gain)
            AudioService.shared.play(.hit)
            dropItemIfPossible(afterHitting: index, golden: false)

        case .goldenBug:
            let gain = GameConfig.goldenPoints * multiplier
            score += gain
            combo += 1
            lastGain = gain
            didChangeScore = true
            lastHit = HitEvent(kind: .goldenBug, holeIndex: index, points: gain)
            AudioService.shared.play(.golden)
            dropItemIfPossible(afterHitting: index, golden: true)

        case .bomb:
            score = max(0, score - GameConfig.bombPenalty)
            combo = 0
            lastGain = -GameConfig.bombPenalty
            didChangeScore = true
            lastHit = HitEvent(kind: .bomb, holeIndex: index, points: -GameConfig.bombPenalty)
            AudioService.shared.play(.bomb)

        case .item:
            collectItem(tappedItem ?? .broom)
            lastHit = HitEvent(kind: .item, holeIndex: index, points: 0)

        case .empty:
            return
        }

        if didChangeScore {
            lastGainToken &+= 1
        }
    }

    // MARK: - Items

    /// 打倒 Bug / 金色 Bug 後，依機率在另一個空洞口掉落除蟲掃帚。
    private func dropItemIfPossible(afterHitting index: Int, golden: Bool) {
        // 沒有新增洞口時，掃帚沒有作用，因此不掉落。
        guard addedHoleCount > 0 else { return }

        let chance = golden ? GameConfig.goldenItemDropChance : GameConfig.bugItemDropChance
        guard Double.random(in: 0..<1) < chance else { return }

        spawnItem(excluding: index)
    }

    /// 在隨機一個已解鎖的空洞口放上除蟲掃帚；盡量避開剛剛點擊的位置。
    private func spawnItem(excluding excludedIndex: Int) {
        let emptyIndices = holes.indices.filter {
            holes[$0].isUnlocked && holes[$0].content == .empty
        }
        guard !emptyIndices.isEmpty else { return }

        let preferred = emptyIndices.filter { $0 != excludedIndex }
        guard let index = (preferred.isEmpty ? emptyIndices : preferred).randomElement() else { return }

        holes[index].content = .item
        holes[index].item = .broom
        holes[index].expireAt = Date().addingTimeInterval(GameConfig.itemStayDuration)
    }

    /// 撿起道具並立即生效。
    private func collectItem(_ item: ItemType) {
        switch item {
        case .broom:
            let removedIndex = removeRandomAddedHole()
            announcement = GameAnnouncement(
                text: removedIndex == nil ? "🧹 沒有可清除的新增洞口" : "🧹 清除 1 個新增洞口！",
                kind: .item
            )
        }

        // 掃完之後重新開始計算下一個新洞口的出現時間。
        extraHoleAccumulator = 0
        nextExtraHoleDelay = Double.random(in: GameConfig.extraHoleDelayRange)
        AudioService.shared.play(.golden)
    }

    // MARK: - Extra holes

    /// 隨機解鎖一個尚未開啟的預留位置，並立刻在該位置生成內容。
    @discardableResult
    private func addExtraHole(progress: Double) -> Int? {
        let lockedIndices = GameConfig.extraSlotIndices.filter { !holes[$0].isUnlocked }
        guard let index = lockedIndices.randomElement() else { return nil }

        holes[index].isUnlocked = true
        holes[index].content = .empty
        holes[index].expireAt = nil
        holes[index].item = nil

        announcement = GameAnnouncement(text: "新洞口出現！", kind: .newHole)
        spawn(progress: progress, in: index)
        return index
    }

    /// 除蟲掃帚：從目前仍開啟的新增位置中隨機挑 1 個，將其關閉並清空內容。
    /// 被掃掉的 Bug、炸彈與道具都不計分、不扣分、也不影響連擊。
    @discardableResult
    private func removeRandomAddedHole() -> Int? {
        let activeExtraIndices = GameConfig.extraSlotIndices.filter { holes[$0].isUnlocked }
        guard let index = activeExtraIndices.randomElement() else { return nil }

        holes[index].isUnlocked = false
        holes[index].content = .empty
        holes[index].expireAt = nil
        holes[index].item = nil
        return index
    }

    // MARK: - Game loop

    /// 每 0.1 秒 tick 一次；依真實經過時間累計整秒、生成、新增洞口與過期，時間到就結算。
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
        extraHoleAccumulator += delta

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

        // 隨機時間到就解鎖一個新位置（最多 16 個）。
        if extraHoleAccumulator >= nextExtraHoleDelay {
            extraHoleAccumulator = 0
            nextExtraHoleDelay = Double.random(in: GameConfig.extraHoleDelayRange)
            addExtraHole(progress: progress)
        }

        if spawnAccumulator >= GameConfig.spawnInterval(progress: progress) {
            spawn(progress: progress)
            spawnAccumulator = 0
        }

        expireHoles()
    }

    /// 隨機挑一個已解鎖的空洞口，依 70% / 10% / 20% 機率生成內容並設定到期時間。
    private func spawn(progress: Double) {
        let emptyIndices = holes.indices.filter {
            holes[$0].isUnlocked && holes[$0].content == .empty
        }
        guard let index = emptyIndices.randomElement() else { return }

        spawn(progress: progress, in: index)
    }

    /// 在指定洞口生成內容（呼叫端需確保該洞口已解鎖且為空）。
    private func spawn(progress: Double, in index: Int) {
        guard holes.indices.contains(index), holes[index].isUnlocked, holes[index].content == .empty else {
            return
        }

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
        holes[index].item = nil
        holes[index].expireAt = Date().addingTimeInterval(duration)
    }

    /// 清空所有已到期的洞口；Bug / 金色 Bug 過期會歸零連擊，炸彈與道具過期不處罰。
    private func expireHoles() {
        let now = Date()

        for index in holes.indices {
            guard holes[index].isUnlocked,
                  let expireAt = holes[index].expireAt,
                  expireAt <= now else { continue }

            let expiredContent = holes[index].content
            holes[index].content = .empty
            holes[index].expireAt = nil
            holes[index].item = nil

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
            holes[index].item = nil
        }
    }
}

// MARK: - Testing & Preview helpers

extension GameState {
    /// 單元測試與 Preview 專用：直接指定某個位置的內容（必要時會解鎖該位置）。
    func _setHoleForTesting(
        index: Int,
        content: HoleContent,
        expireAt: Date? = nil,
        item: ItemType? = nil
    ) {
        guard holes.indices.contains(index) else { return }
        if content != .empty || item != nil {
            holes[index].isUnlocked = true
        }
        holes[index].content = content
        holes[index].expireAt = expireAt
        holes[index].item = item
    }

    /// 單元測試專用：立刻執行一次過期檢查。
    func _expireHolesForTesting() {
        expireHoles()
    }

    /// 單元測試專用：立刻解鎖一個新增位置，回傳被解鎖的索引。
    @discardableResult
    func _addExtraHoleForTesting() -> Int? {
        addExtraHole(progress: 0)
    }

    /// 單元測試專用：立刻在空洞口生成一個除蟲掃帚。
    func _spawnItemForTesting() {
        spawnItem(excluding: -1)
    }

    /// 單元測試專用：把下一個新洞口的倒數設成指定秒數（呼叫前會歸零累計器）。
    func _setNextExtraHoleDelayForTesting(_ delay: TimeInterval) {
        extraHoleAccumulator = 0
        nextExtraHoleDelay = delay
    }

    /// Preview 專用：直接載入指定的畫面狀態（不啟動計時 Task），並放上示範內容。
    func _loadPreviewState(score: Int, combo: Int, timeLeft: Int, isPlaying: Bool) {
        self.score = score
        self.combo = combo
        self.timeLeft = timeLeft
        phase = .playing
        isPlayingCover = isPlaying
        isNewRecord = false
        announcement = nil
        lastHit = nil

        let farFuture = Date().addingTimeInterval(600)
        let demo: [(Int, HoleContent, ItemType?)] = [
            (6, .bug, nil),
            (12, .goldenBug, nil),
            (18, .bomb, nil),
            (0, .item, .broom),
            (3, .bug, nil)
        ]
        for (index, content, item) in demo {
            holes[index].isUnlocked = true
            holes[index].content = content
            holes[index].item = item
            holes[index].expireAt = content == .empty ? nil : farFuture
        }
    }

    /// Preview / 測試專用：立刻結束目前這局，產生結算畫面。
    func _finishForTesting() {
        finish()
    }
}
