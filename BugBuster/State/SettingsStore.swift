import Foundation
import Observation

/// 使用者偏好設定，透過 UserDefaults 持久化。
@Observable
final class SettingsStore {
    static let allowedDurations = [30, 60, 90]

    private enum Keys {
        static let musicOn = "bugbuster.settings.musicOn"
        static let sfxOn = "bugbuster.settings.sfxOn"
        static let duration = "bugbuster.settings.duration"
        static let hasSeenTutorial = "bugbuster.settings.hasSeenTutorial"
    }

    @ObservationIgnored private let defaults: UserDefaults

    var musicOn = true {
        didSet {
            guard musicOn != oldValue else { return }
            defaults.set(musicOn, forKey: Keys.musicOn)
            AudioService.shared.musicEnabled = musicOn
        }
    }

    var sfxOn = true {
        didSet {
            guard sfxOn != oldValue else { return }
            defaults.set(sfxOn, forKey: Keys.sfxOn)
            AudioService.shared.sfxEnabled = sfxOn
        }
    }

    /// 30 / 60 / 90 秒；非允許值會自動回到 60 秒。
    var duration = 60 {
        didSet {
            guard duration != oldValue else { return }
            guard Self.allowedDurations.contains(duration) else {
                // 在 didSet 內再次賦值不會重入 didSet，因此這裡要手動寫入備援值。
                duration = 60
                defaults.set(60, forKey: Keys.duration)
                return
            }
            defaults.set(duration, forKey: Keys.duration)
        }
    }

    var hasSeenTutorial = false {
        didSet {
            guard hasSeenTutorial != oldValue else { return }
            defaults.set(hasSeenTutorial, forKey: Keys.hasSeenTutorial)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        if defaults.object(forKey: Keys.musicOn) != nil {
            musicOn = defaults.bool(forKey: Keys.musicOn)
        }
        if defaults.object(forKey: Keys.sfxOn) != nil {
            sfxOn = defaults.bool(forKey: Keys.sfxOn)
        }

        let storedDuration = defaults.integer(forKey: Keys.duration)
        duration = Self.allowedDurations.contains(storedDuration) ? storedDuration : 60
        hasSeenTutorial = defaults.bool(forKey: Keys.hasSeenTutorial)

        // init 內的賦值不會觸發 didSet，因此在最後把讀到的值同步給 AudioService。
        AudioService.shared.musicEnabled = musicOn
        AudioService.shared.sfxEnabled = sfxOn
    }
}
