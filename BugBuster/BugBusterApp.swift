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

                    #if DEBUG
                    // 僅供開發截圖／除錯：以環境變數 BUGBUSTER_AUTOSTART=1 直接開始一局。
                    if ProcessInfo.processInfo.environment["BUGBUSTER_AUTOSTART"] == "1" {
                        settings.hasSeenTutorial = true
                        game.startGame()
                    }
                    #endif
                }
        }
    }
}
