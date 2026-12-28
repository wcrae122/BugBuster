import AVFoundation
import AudioToolbox
import Foundation

enum SFX: String, CaseIterable {
    case hit
    case golden
    case bomb
    case gameover
}

/// 音訊播放服務：背景音樂（mp3，循環播放）與四個音效（wav）。
/// 所有資源都採「找不到就安靜略過 / 系統音備案」策略，缺少檔案時不會 crash。
final class AudioService {
    static let shared = AudioService()

    /// 音樂開關。切換時會立刻停止或恢復目前被要求的 BGM。
    var musicEnabled = true {
        didSet {
            guard musicEnabled != oldValue else { return }
            if musicEnabled {
                if isBGMRequested {
                    startBGMPlayer()
                }
            } else {
                bgmPlayer?.stop()
                bgmPlayer?.currentTime = 0
            }
        }
    }

    /// 音效開關。關閉後 play(_:) 直接 return。
    var sfxEnabled = true

    /// 遊戲目前是否「想要」播放 BGM；用來在靜音後重新開啟時決定是否恢復。
    private(set) var isBGMRequested = false

    private var bgmPlayer: AVAudioPlayer?
    private var sfxPlayers: [SFX: AVAudioPlayer] = [:]

    private init() {
        preloadSFX()
    }

    // MARK: - Session

    /// 設定為 .ambient：與其他 App 混音，並尊重裝置的靜音開關。
    func configureSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    // MARK: - BGM

    /// 要求播放背景音樂；若音樂開關關閉或檔案不存在，不會 crash。
    func playBGM() {
        isBGMRequested = true
        startBGMPlayer()
    }

    /// 停止背景音樂並回到開頭。
    func stopBGM() {
        isBGMRequested = false
        bgmPlayer?.stop()
        bgmPlayer?.currentTime = 0
    }

    /// 暫停 BGM（遊戲暫停時使用），保留播放位置。
    func pauseBGM() {
        guard isBGMRequested else { return }
        bgmPlayer?.pause()
    }

    /// 從暫停位置繼續 BGM。
    func resumeBGM() {
        guard isBGMRequested, musicEnabled, let player = bgmPlayer, !player.isPlaying else { return }
        player.play()
    }

    // MARK: - SFX

    /// 播放指定音效；音效關閉時不播放。
    /// 對應的 wav 不存在時，改用 AudioServicesPlaySystemSound 作為備案。
    func play(_ sfx: SFX) {
        guard sfxEnabled else { return }

        if let player = sfxPlayers[sfx] {
            player.currentTime = 0
            if player.play() {
                return
            }
        }
        AudioServicesPlaySystemSound(systemSoundID(for: sfx))
    }

    // MARK: - Loading

    private func startBGMPlayer() {
        guard musicEnabled, isBGMRequested else { return }

        if bgmPlayer == nil, let url = Bundle.main.url(forResource: "bgm", withExtension: "mp3") {
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.numberOfLoops = -1
                player.volume = 0.32
                player.prepareToPlay()
                bgmPlayer = player
            } catch {
                // 檔案損壞或無法解碼：維持 nil，遊戲照常進行。
                bgmPlayer = nil
            }
        }

        guard let player = bgmPlayer else { return }
        if !player.isPlaying {
            player.currentTime = 0
            player.play()
        }
    }

    private func preloadSFX() {
        for sfx in SFX.allCases {
            guard let url = Bundle.main.url(forResource: sfx.rawValue, withExtension: "wav") else {
                continue
            }
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.prepareToPlay()
                sfxPlayers[sfx] = player
            } catch {
                // 略過無法載入的音效，play(_:) 會自動走系統音備案。
                continue
            }
        }
    }

    private func systemSoundID(for sfx: SFX) -> SystemSoundID {
        switch sfx {
        case .hit:
            return 1104
        case .golden:
            return 1025
        case .bomb:
            return 1005
        case .gameover:
            return 1006
        }
    }
}
