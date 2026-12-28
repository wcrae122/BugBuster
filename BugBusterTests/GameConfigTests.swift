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

    func testMultiplierAtComboThresholdsZeroThreeSixNine() {
        XCTAssertEqual(GameConfig.multiplier(forCombo: 0), 1)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 2), 1)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 3), 2)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 5), 2)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 6), 3)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 9), 3)
        XCTAssertEqual(GameConfig.multiplier(forCombo: 999), GameConfig.maxMultiplier)
        XCTAssertEqual(GameConfig.multiplier(forCombo: -5), 1)
    }
}
