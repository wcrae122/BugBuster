import Foundation

/// 僅供 #Preview 使用的假資料工廠，隔離在獨立的 UserDefaults suite，避免汙染真實資料。
@MainActor
enum PreviewFixtures {
    static func defaults(suite: String) -> UserDefaults {
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    static func settings(suite: String) -> SettingsStore {
        SettingsStore(defaults: defaults(suite: suite))
    }

    static func game(
        score: Int,
        combo: Int,
        timeLeft: Int,
        isPlaying: Bool,
        suite: String
    ) -> GameState {
        let game = GameState()
        game._loadPreviewState(score: score, combo: combo, timeLeft: timeLeft, isPlaying: isPlaying)
        game.settings = settings(suite: suite)
        game.scores = scores(suite: suite, values: [])
        return game
    }

    static func scores(suite: String, values: [Int]) -> ScoreStore {
        let store = ScoreStore(defaults: defaults(suite: suite))
        for value in values {
            store.add(value)
        }
        return store
    }
}
