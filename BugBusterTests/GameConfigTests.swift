import XCTest
@testable import BugBuster

final class GameConfigTests: XCTestCase {

    func testSpawnIntervalInterpolatesLinearlyFromZeroPointNineToZeroPointFour() {
        XCTAssertEqual(GameConfig.spawnInterval(progress: 0), 0.9, accuracy: 0.0001)
        XCTAssertEqual(GameConfig.spawnInterval(progress: 0.5), 0.65, accuracy: 0.0001)
        XCTAssertEqual(GameConfig.spawnInterval(progress: 1), 0.4, accuracy: 0.0001)

        // 超出 0...1 的進度會被夾住，不會產生負的生成間隔。
        XCTAssertEqual(GameConfig.spawnInterval(progress: -1), 0.9, accuracy: 0.0001)
        XCTAssertEqual(GameConfig.spawnInterval(progress: 2), 0.4, accuracy: 0.0001)
    }

    func testStayDurationInterpolatesLinearlyAndGoldenBugIsSeventyPercent() {
        XCTAssertEqual(GameConfig.stayDuration(progress: 0), 1.4, accuracy: 0.0001)
        XCTAssertEqual(GameConfig.stayDuration(progress: 0.5), 1.0, accuracy: 0.0001)
        XCTAssertEqual(GameConfig.stayDuration(progress: 1), 0.6, accuracy: 0.0001)

        XCTAssertEqual(
            GameConfig.stayDuration(progress: 0, for: .goldenBug),
            1.4 * 0.7,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            GameConfig.stayDuration(progress: 1, for: .goldenBug),
            0.6 * 0.7,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            GameConfig.stayDuration(progress: 0.5, for: .bug),
            1.0,
            accuracy: 0.0001
        )
    }

    func testMultiplierAtComboThresholdsZeroThreeSixNineAndBeyond() {
        XCTAssertEqual(GameConfig.multiplier(forCombo: 0), 1)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 2), 1)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 3), 2)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 5), 2)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 6), 3)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 9), 4)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 12), 5)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 30), 11)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 999), 334)
        XCTAssertEqual(GameConfig.multiplier(forCombo: -5), 1)
    }

    func testBoardHasFiveByFiveSlotsWithCenteredThreeByThreeStart() {
        XCTAssertEqual(GameConfig.gridSize, 9)
        XCTAssertEqual(GameConfig.initialHoleCount, 9)
        XCTAssertEqual(GameConfig.totalSlots, 25)
        XCTAssertEqual(GameConfig.gridColumns, 5)
        XCTAssertEqual(GameConfig.initialUnlockedIndices.count, 9)
        XCTAssertEqual(GameConfig.extraSlotIndices.count, 16)
        XCTAssertTrue(GameConfig.initialUnlockedIndices.isDisjoint(with: Set(GameConfig.extraSlotIndices)))

        // 初始 3×3 置中：6,7,8 / 11,12,13 / 16,17,18；四個角落皆為預留位置。
        XCTAssertEqual(GameConfig.initialUnlockedIndices, [6, 7, 8, 11, 12, 13, 16, 17, 18])
        for corner in [0, 4, 20, 24] {
            XCTAssertTrue(GameConfig.extraSlotIndices.contains(corner))
        }
    }
}
