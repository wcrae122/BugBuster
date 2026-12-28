import XCTest
@testable import BugBuster

@MainActor
final class SettingsStoreTests: XCTestCase {

    private func makeDefaults() -> (defaults: UserDefaults, suiteName: String) {
        let suiteName = "BugBusterTests.SettingsStore.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }

    func testDefaultsAndPersistence() {
        let (defaults, suiteName) = makeDefaults()
        defer {
            defaults.removePersistentDomain(forName: suiteName)
            AudioService.shared.musicEnabled = true
            AudioService.shared.sfxEnabled = true
        }

        let store = SettingsStore(defaults: defaults)
        XCTAssertTrue(store.musicOn)
        XCTAssertTrue(store.sfxOn)
        XCTAssertEqual(store.duration, 60)
        XCTAssertFalse(store.hasSeenTutorial)

        store.musicOn = false
        store.sfxOn = false
        store.duration = 90
        store.hasSeenTutorial = true

        // 重新建立 Store，確認所有值都從 UserDefaults 還原。
        let reloaded = SettingsStore(defaults: defaults)
        XCTAssertFalse(reloaded.musicOn)
        XCTAssertFalse(reloaded.sfxOn)
        XCTAssertEqual(reloaded.duration, 90)
        XCTAssertTrue(reloaded.hasSeenTutorial)
    }

    func testInvalidDurationFallsBackToSixtyAndPersistsFallback() {
        let (defaults, suiteName) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = SettingsStore(defaults: defaults)
        store.duration = 90
        store.duration = 45

        XCTAssertEqual(store.duration, 60)
        XCTAssertEqual(SettingsStore(defaults: defaults).duration, 60)
    }

    func testTogglesPropagateToAudioServiceImmediately() {
        let (defaults, suiteName) = makeDefaults()
        defer {
            defaults.removePersistentDomain(forName: suiteName)
            AudioService.shared.musicEnabled = true
            AudioService.shared.sfxEnabled = true
        }

        let store = SettingsStore(defaults: defaults)

        store.musicOn = false
        XCTAssertFalse(AudioService.shared.musicEnabled)
        store.sfxOn = false
        XCTAssertFalse(AudioService.shared.sfxEnabled)

        store.musicOn = true
        XCTAssertTrue(AudioService.shared.musicEnabled)
        store.sfxOn = true
        XCTAssertTrue(AudioService.shared.sfxEnabled)
    }
}
