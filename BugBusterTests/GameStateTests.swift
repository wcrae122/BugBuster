import XCTest
@testable import BugBuster

@MainActor
final class GameStateTests: XCTestCase {

    // MARK: - Helpers

    private func makeSUT(
        duration: Int = 60
    ) -> (game: GameState, settings: SettingsStore, scores: ScoreStore, defaults: UserDefaults, suiteName: String) {
        let suiteName = "BugBusterTests.GameState.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        let settings = SettingsStore(defaults: defaults)
        settings.musicOn = false
        settings.sfxOn = false
        settings.duration = duration

        let scores = ScoreStore(defaults: defaults)
        let game = GameState()
        game.settings = settings
        game.scores = scores

        return (game, settings, scores, defaults, suiteName)
    }

    private func cleanUp(
        game: GameState,
        defaults: UserDefaults,
        suiteName: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        game.quitToHome()
        defaults.removePersistentDomain(forName: suiteName)
    }

    // MARK: - Scoring

    func testScoreNeverDropsBelowZero() {
        let sut = makeSUT()
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()

        sut.game._setHoleForTesting(index: 6, content: .bug)
        sut.game.tap(hole: 6)
        XCTAssertEqual(sut.game.score, 10)

        sut.game._setHoleForTesting(index: 7, content: .bomb)
        sut.game.tap(hole: 7)
        XCTAssertEqual(sut.game.score, 0)
        XCTAssertEqual(sut.game.lastGain, -GameConfig.bombPenalty)

        // 分數已經是 0 時再點一顆炸彈，仍然維持 0。
        sut.game._setHoleForTesting(index: 8, content: .bomb)
        sut.game.tap(hole: 8)
        XCTAssertEqual(sut.game.score, 0)
        XCTAssertGreaterThanOrEqual(sut.game.score, 0)
    }

    func testBombResetsComboAndMultiplier() {
        let sut = makeSUT()
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()

        for index in [6, 7] {
            sut.game._setHoleForTesting(index: index, content: .bug)
            sut.game.tap(hole: index)
        }
        XCTAssertEqual(sut.game.combo, 2)
        XCTAssertEqual(sut.game.score, 20)

        sut.game._setHoleForTesting(index: 11, content: .bomb)
        sut.game.tap(hole: 11)

        XCTAssertEqual(sut.game.combo, 0)
        XCTAssertEqual(sut.game.multiplier, 1)
        XCTAssertEqual(sut.game.score, 0)
        XCTAssertEqual(sut.game.lastGain, -30)
        XCTAssertEqual(sut.game.holes[11].content, .empty)
        XCTAssertNil(sut.game.holes[11].expireAt)
    }

    func testHitAndGoldenScoresApplyCurrentComboMultiplier() {
        let sut = makeSUT()
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()

        // 前三隻：連擊 0、1、2，倍率仍是 ×1，各得 10 分。
        for index in [6, 7, 8] {
            sut.game._setHoleForTesting(index: index, content: .bug)
            sut.game.tap(hole: index)
        }
        XCTAssertEqual(sut.game.score, 30)
        XCTAssertEqual(sut.game.combo, 3)
        XCTAssertEqual(sut.game.multiplier, 2)

        // 第四隻是金色 Bug：50 × 2 = 100 分。
        sut.game._setHoleForTesting(index: 12, content: .goldenBug)
        sut.game.tap(hole: 12)
        XCTAssertEqual(sut.game.lastGain, 100)
        XCTAssertEqual(sut.game.score, 130)
        XCTAssertEqual(sut.game.combo, 4)
        XCTAssertEqual(sut.game.holes[12].content, .empty)
    }

    func testExpiredBugResetsComboButExpiredBombDoesNotPenalize() {
        let sut = makeSUT()
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()

        sut.game._setHoleForTesting(index: 6, content: .bug)
        sut.game.tap(hole: 6)
        XCTAssertEqual(sut.game.combo, 1)
        XCTAssertEqual(sut.game.score, 10)

        // Bug 過期：洞口清空、連擊歸零、分數不變。
        sut.game._setHoleForTesting(index: 7, content: .bug, expireAt: Date().addingTimeInterval(-1))
        sut.game._expireHolesForTesting()
        XCTAssertEqual(sut.game.holes[7].content, .empty)
        XCTAssertEqual(sut.game.combo, 0)
        XCTAssertEqual(sut.game.score, 10)

        // 重新累積連擊後，炸彈過期不扣分、也不歸零連擊。
        sut.game._setHoleForTesting(index: 8, content: .bug)
        sut.game.tap(hole: 8)
        XCTAssertEqual(sut.game.combo, 1)
        XCTAssertEqual(sut.game.score, 20)

        sut.game._setHoleForTesting(index: 11, content: .bomb, expireAt: Date().addingTimeInterval(-1))
        sut.game._expireHolesForTesting()
        XCTAssertEqual(sut.game.holes[11].content, .empty)
        XCTAssertEqual(sut.game.combo, 1)
        XCTAssertEqual(sut.game.score, 20)

        // 金色 Bug 過期同樣會歸零連擊。
        sut.game._setHoleForTesting(index: 12, content: .goldenBug, expireAt: Date().addingTimeInterval(-1))
        sut.game._expireHolesForTesting()
        XCTAssertEqual(sut.game.combo, 0)
        XCTAssertEqual(sut.game.score, 20)
    }

    func testComboAndMultiplierHaveNoUpperLimit() {
        let sut = makeSUT()
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()

        // 連續命中 12 隻 Bug：連擊 0...11 對應的倍率為 1,1,1, 2,2,2, 3,3,3, 4,4,4。
        let expectedScore = (1 + 1 + 1 + 2 + 2 + 2 + 3 + 3 + 3 + 4 + 4 + 4) * GameConfig.bugPoints
        for _ in 0..<12 {
            sut.game._setHoleForTesting(index: 6, content: .bug)
            sut.game.tap(hole: 6)
        }

        XCTAssertEqual(sut.game.combo, 12)
        XCTAssertEqual(sut.game.multiplier, 5)
        XCTAssertEqual(sut.game.score, expectedScore)

        // 第 13 隻套用 ×5：10 × 5 = 50。
        sut.game._setHoleForTesting(index: 6, content: .bug)
        sut.game.tap(hole: 6)
        XCTAssertEqual(sut.game.combo, 13)
        XCTAssertEqual(sut.game.multiplier, 5)
        XCTAssertEqual(sut.game.lastGain, 50)
        XCTAssertEqual(sut.game.score, expectedScore + 50)
    }

    // MARK: - Extra holes & items

    func testExtraHoleUnlocksAndBroomClearsOneRandomAddedHoleWithoutResettingCombo() {
        let sut = makeSUT()
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()
        XCTAssertEqual(sut.game.unlockedHoleCount, 9)
        XCTAssertEqual(sut.game.addedHoleCount, 0)
        XCTAssertEqual(sut.game.holes.filter { !$0.isUnlocked }.count, 16)
        XCTAssertEqual(sut.game.unlockedHoleCount, GameConfig.initialHoleCount)
        XCTAssertEqual(sut.game.holes.first(where: { $0.id == 12 })?.isUnlocked, true)
        XCTAssertEqual(sut.game.holes.first(where: { $0.id == 0 })?.isUnlocked, false)

        // 解鎖兩個新增位置：每次都只多一個，且一定是原本鎖著的預留格。
        guard let firstExtra = sut.game._addExtraHoleForTesting(),
              let secondExtra = sut.game._addExtraHoleForTesting() else {
            return XCTFail("應該要能解鎖新增洞口")
        }
        XCTAssertNotEqual(firstExtra, secondExtra)
        XCTAssertFalse(GameConfig.initialUnlockedIndices.contains(firstExtra))
        XCTAssertFalse(GameConfig.initialUnlockedIndices.contains(secondExtra))
        XCTAssertEqual(sut.game.unlockedHoleCount, 11)
        XCTAssertEqual(sut.game.addedHoleCount, 2)
        XCTAssertEqual(sut.game.announcement?.kind, .newHole)

        // 在新增洞口打中一隻 Bug，建立連擊。
        sut.game._setHoleForTesting(index: firstExtra, content: .bug)
        sut.game.tap(hole: firstExtra)
        XCTAssertEqual(sut.game.combo, 1)
        XCTAssertEqual(sut.game.score, 10)

        // 撿到第一把除蟲掃帚：只隨機清除 1 個新增洞口，另一個保留。
        sut.game._setHoleForTesting(index: 6, content: .item, item: .broom)
        sut.game.tap(hole: 6)

        XCTAssertEqual(sut.game.unlockedHoleCount, 10)
        XCTAssertEqual(sut.game.addedHoleCount, 1)
        let remainingExtras = sut.game.holes.filter { !GameConfig.initialUnlockedIndices.contains($0.id) && $0.isUnlocked }
        XCTAssertEqual(remainingExtras.count, 1)
        XCTAssertTrue([firstExtra, secondExtra].contains(remainingExtras[0].id))

        guard let clearedIndex = [firstExtra, secondExtra].first(where: { !sut.game.holes[$0].isUnlocked }) else {
            return XCTFail("應該要有一個新增洞口被掃帚清除")
        }
        XCTAssertEqual(sut.game.holes[clearedIndex].content, .empty)
        XCTAssertNil(sut.game.holes[clearedIndex].expireAt)
        XCTAssertNil(sut.game.holes[clearedIndex].item)

        XCTAssertEqual(sut.game.combo, 1)
        XCTAssertEqual(sut.game.score, 10)
        XCTAssertEqual(sut.game.lastHit?.kind, .item)
        XCTAssertEqual(sut.game.announcement?.kind, .item)
        XCTAssertEqual(sut.game.announcement?.text, "🧹 清除 1 個新增洞口！")

        // 第二把掃帚再清除剩下的那一個，最後回到 3×3。
        sut.game._setHoleForTesting(index: 6, content: .item, item: .broom)
        sut.game.tap(hole: 6)

        XCTAssertEqual(sut.game.unlockedHoleCount, 9)
        XCTAssertEqual(sut.game.addedHoleCount, 0)
        XCTAssertTrue(sut.game.holes.allSatisfy { hole in
            !hole.isUnlocked ? (hole.content == .empty && hole.expireAt == nil && hole.item == nil) : true
        })
        XCTAssertEqual(sut.game.combo, 1)
        XCTAssertEqual(sut.game.score, 10)
    }

    func testDroppedBroomSpawnsInEmptyHoleAndExpiresWithoutPenalty() {
        let sut = makeSUT()
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()
        _ = sut.game._addExtraHoleForTesting()

        // 清空所有洞口，保留新增洞口，確保掃帚一定有位置可掉。
        for index in 0..<GameConfig.totalSlots where sut.game.holes[index].isUnlocked {
            sut.game._setHoleForTesting(index: index, content: .empty)
        }

        sut.game._setHoleForTesting(index: 6, content: .bug)
        sut.game.tap(hole: 6)
        XCTAssertEqual(sut.game.combo, 1)

        // 先清掉剛剛命中時可能隨機掉落的掃帚，讓下面只驗證一個道具。
        for index in 0..<GameConfig.totalSlots where sut.game.holes[index].content == .item {
            sut.game._setHoleForTesting(index: index, content: .empty)
        }

        sut.game._spawnItemForTesting()
        let itemHoles = sut.game.holes.filter { $0.content == .item }
        XCTAssertEqual(itemHoles.count, 1)
        XCTAssertEqual(itemHoles.first?.item, .broom)
        XCTAssertNotNil(itemHoles.first?.expireAt)

        // 讓掃帚過期：只是消失，不扣分、不歸零連擊。
        sut.game._setHoleForTesting(
            index: itemHoles[0].id,
            content: .item,
            expireAt: Date().addingTimeInterval(-1),
            item: .broom
        )
        sut.game._expireHolesForTesting()

        XCTAssertEqual(sut.game.holes[itemHoles[0].id].content, .empty)
        XCTAssertNil(sut.game.holes[itemHoles[0].id].item)
        XCTAssertEqual(sut.game.combo, 1)
        XCTAssertEqual(sut.game.score, 10)
        XCTAssertEqual(sut.game.addedHoleCount, 1)
    }

    func testNewExtraHoleAppearsThroughGameLoop() async throws {
        let sut = makeSUT(duration: 30)
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()
        sut.game._setNextExtraHoleDelayForTesting(0.15)

        // 等待約 0.55 秒，讓 tick 累計超過 0.15 秒並解鎖一個新位置。
        try await Task.sleep(nanoseconds: 550_000_000)

        XCTAssertEqual(sut.game.addedHoleCount, 1)
        XCTAssertEqual(sut.game.unlockedHoleCount, 10)
        XCTAssertTrue(sut.game.holes.contains { !GameConfig.initialUnlockedIndices.contains($0.id) && $0.isUnlocked })
    }

    func testTappingLockedSlotDoesNothing() {
        let sut = makeSUT()
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()
        guard let lockedIndex = sut.game.holes.first(where: { !$0.isUnlocked })?.id else {
            return XCTFail("初始應有 16 個未解鎖位置")
        }

        sut.game.tap(hole: lockedIndex)
        XCTAssertEqual(sut.game.score, 0)
        XCTAssertEqual(sut.game.combo, 0)
        XCTAssertNil(sut.game.lastHit)
        XCTAssertFalse(sut.game.holes[lockedIndex].isUnlocked)
    }

    func testTappingEmptyHoleDoesNothing() {
        let sut = makeSUT()
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()
        for index in 0..<GameConfig.totalSlots {
            sut.game._setHoleForTesting(index: index, content: .empty)
        }

        sut.game.tap(hole: 6)
        XCTAssertEqual(sut.game.score, 0)
        XCTAssertEqual(sut.game.combo, 0)
        XCTAssertEqual(sut.game.lastGain, 0)
        XCTAssertEqual(sut.game.lastGainToken, 0)
    }

    // MARK: - Timer / pause / replay

    func testPauseFreezesTimeLeftAndResumeContinues() async throws {
        let sut = makeSUT(duration: 30)
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()
        XCTAssertEqual(sut.game.phase, .playing)
        XCTAssertEqual(sut.game.timeLeft, 30)

        // 跑約 1.35 秒，至少跨過一次整秒。
        try await Task.sleep(nanoseconds: 1_350_000_000)
        XCTAssertLessThan(sut.game.timeLeft, 30)

        sut.game.pause()
        XCTAssertEqual(sut.game.phase, .paused)

        let pausedTimeLeft = sut.game.timeLeft
        let frozenExpireDates = sut.game.holes.map(\.expireAt)

        // 暫停期間再等 0.6 秒：倒數與洞口到期時間都不能變。
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertEqual(sut.game.timeLeft, pausedTimeLeft)
        XCTAssertEqual(sut.game.holes.map(\.expireAt), frozenExpireDates)

        // 繼續後倒數要重新開始跑。
        sut.game.resume()
        XCTAssertEqual(sut.game.phase, .playing)

        try await Task.sleep(nanoseconds: 1_300_000_000)
        XCTAssertLessThan(sut.game.timeLeft, pausedTimeLeft)
    }

    func testReplayStartsFreshRoundWithoutClosingCover() {
        let sut = makeSUT()
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        sut.game.startGame()
        sut.game._setHoleForTesting(index: 6, content: .bug)
        sut.game.tap(hole: 6)
        XCTAssertEqual(sut.game.score, 10)

        sut.game._finishForTesting()

        XCTAssertEqual(sut.game.phase, .gameOver)
        XCTAssertTrue(sut.game.showResult)
        XCTAssertTrue(sut.game.isPlayingCover)
        XCTAssertTrue(sut.game.isNewRecord)
        XCTAssertEqual(sut.scores.records.map(\.score), [10])

        // 再玩一次：不回首頁、不關閉 cover，直接重置並開始新局。
        sut.game.replay()

        XCTAssertEqual(sut.game.phase, .playing)
        XCTAssertFalse(sut.game.showResult)
        XCTAssertTrue(sut.game.isPlayingCover)
        XCTAssertEqual(sut.game.score, 0)
        XCTAssertEqual(sut.game.combo, 0)
        XCTAssertEqual(sut.game.timeLeft, 60)
        XCTAssertFalse(sut.game.isNewRecord)

        // 上一局的成績仍保留在排行榜。
        XCTAssertEqual(sut.scores.records.map(\.score), [10])
    }

    func testNewRecordIsOnlyAwardedWhenBeatingPreviousBest() {
        let sut = makeSUT()
        defer { cleanUp(game: sut.game, defaults: sut.defaults, suiteName: sut.suiteName) }

        // 第一局：10 分，破紀錄（之前最高 0 分）。
        sut.game.startGame()
        sut.game._setHoleForTesting(index: 6, content: .bug)
        sut.game.tap(hole: 6)
        sut.game._finishForTesting()
        XCTAssertTrue(sut.game.isNewRecord)

        // 第二局：50 分，再破紀錄。
        sut.game.replay()
        sut.game._setHoleForTesting(index: 6, content: .goldenBug)
        sut.game.tap(hole: 6)
        sut.game._finishForTesting()
        XCTAssertTrue(sut.game.isNewRecord)
        XCTAssertEqual(sut.scores.best, 50)

        // 第三局：只拿 10 分，沒有破紀錄。
        sut.game.replay()
        sut.game._setHoleForTesting(index: 6, content: .bug)
        sut.game.tap(hole: 6)
        sut.game._finishForTesting()
        XCTAssertFalse(sut.game.isNewRecord)
        XCTAssertEqual(sut.scores.best, 50)
        XCTAssertEqual(sut.scores.records.map(\.score), [50, 10, 10])
    }
}
