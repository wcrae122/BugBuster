import XCTest
@testable import BugBuster

final class ScoreStoreTests: XCTestCase {

    private func makeDefaults() -> (defaults: UserDefaults, suiteName: String) {
        let suiteName = "BugBusterTests.ScoreStore.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }

    func testKeepsOnlyTopTenSortedDescendingAndPersists() {
        let (defaults, suiteName) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = ScoreStore(defaults: defaults)
        XCTAssertEqual(store.best, 0)
        XCTAssertTrue(store.records.isEmpty)

        let input = [50, 120, 90, 200, 10, 170, 60, 140, 30, 110, 80, 160, 70]
        for score in input {
            store.add(score)
        }

        let expected = [200, 170, 160, 140, 120, 110, 90, 80, 70, 60]
        XCTAssertEqual(store.records.count, 10)
        XCTAssertEqual(store.records.map(\.score), expected)
        XCTAssertEqual(store.best, 200)
        XCTAssertEqual(store.records.map(\.score), store.records.map(\.score).sorted(by: >))

        // 重新建立 Store，模擬 App 重啟後從 UserDefaults 解碼。
        let reloaded = ScoreStore(defaults: defaults)
        XCTAssertEqual(reloaded.records.map(\.score), expected)
        XCTAssertEqual(reloaded.records.map(\.id), store.records.map(\.id))
        XCTAssertEqual(reloaded.best, 200)

        // 低分不會擠進前 10 名。
        store.add(5)
        XCTAssertEqual(store.records.map(\.score), expected)

        // 高分會擠掉第 10 名，而且仍然只留 10 筆。
        store.add(210)
        XCTAssertEqual(store.records.count, 10)
        XCTAssertEqual(store.records.first?.score, 210)
        XCTAssertEqual(store.records.last?.score, 70)

        let reloadedAgain = ScoreStore(defaults: defaults)
        XCTAssertEqual(reloadedAgain.records.map(\.score), [210, 200, 170, 160, 140, 120, 110, 90, 80, 70])
    }

    func testEqualScoresKeepEarlierRecordFirst() {
        let (defaults, suiteName) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let earlier = ScoreRecord(score: 100, date: Date(timeIntervalSince1970: 1_000))
        let later = ScoreRecord(score: 100, date: Date(timeIntervalSince1970: 2_000))
        let lower = ScoreRecord(score: 50, date: Date(timeIntervalSince1970: 3_000))
        let data = try! JSONEncoder().encode([lower, later, earlier])
        defaults.set(data, forKey: ScoreStore.defaultStorageKey)

        let store = ScoreStore(defaults: defaults)

        XCTAssertEqual(store.records.map(\.id), [earlier.id, later.id, lower.id])
    }

    func testDecodingCorruptDataFallsBackToEmptyWithoutCrash() {
        let (defaults, suiteName) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(Data("not-json".utf8), forKey: ScoreStore.defaultStorageKey)
        let store = ScoreStore(defaults: defaults)

        XCTAssertTrue(store.records.isEmpty)
        XCTAssertEqual(store.best, 0)
    }
}
