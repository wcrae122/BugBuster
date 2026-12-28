import SwiftUI

@main
struct BugBusterApp: App {
    @State private var game = GameState()
    @State private var settings = SettingsStore()
    @State private var scores = ScoreStore()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(game)
                .environment(settings)
                .environment(scores)
                .onAppear {
                    game.settings = settings
                    game.scores = scores
                    AudioService.shared.musicEnabled = settings.musicOn
                    AudioService.shared.sfxEnabled = settings.sfxOn
                    AudioService.shared.configureSession()
                }
        }
    }
}
