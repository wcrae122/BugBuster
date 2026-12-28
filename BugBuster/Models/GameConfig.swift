import Foundation

/// 遊戲的固定規則與數值。所有公式都放在這裡，讓 State 與測試共用同一份真相。
enum GameConfig {
    static let gridSize = 9
    static let bugPoints = 10
    static let goldenPoints = 50
    static let bombPenalty = 30
    static let maxMultiplier = 3
    static let combosPerMultiplierLevel = 3

    /// 0...1 的遊戲進度對應的生成間隔：0.9 秒 → 0.4 秒。
    static let initialSpawnInterval = 0.9
    static let finalSpawnInterval = 0.4

    /// 0...1 的遊戲進度對應的停留時間：1.4 秒 → 0.6 秒。
    static let initialStayDuration = 1.4
    static let finalStayDuration = 0.6

    /// 金色 Bug 的停留時間倍率。
    static let goldenStayMultiplier = 0.7

    /// 出現機率：Bug 70%、金色 Bug 10%、炸彈 20%（合計 100%）。
    static let bugProbability = 0.70
    static let goldenProbability = 0.10
    static let bombProbability = 0.20

    /// 遊戲迴圈的 tick 間隔（秒）。
    static let tickInterval = 0.1

    /// 生成間隔：0.9 → 0.4 線性插值。
    /// - Parameter progress: 已經過時間比例，0...1；超出範圍會自動夾住。
    static func spawnInterval(progress: Double) -> Double {
        let p = clamped(progress)
        return initialSpawnInterval + (finalSpawnInterval - initialSpawnInterval) * p
    }

    /// 一般洞口內容的停留時間：1.4 → 0.6 線性插值。
    /// - Parameter progress: 已經過時間比例，0...1；超出範圍會自動夾住。
    static func stayDuration(progress: Double) -> Double {
        let p = clamped(progress)
        return initialStayDuration + (finalStayDuration - initialStayDuration) * p
    }

    /// 指定內容的停留時間；金色 Bug 為一般停留時間 × 0.7。
    static func stayDuration(progress: Double, for content: HoleContent) -> Double {
        let base = stayDuration(progress: progress)
        return content == .goldenBug ? base * goldenStayMultiplier : base
    }

    /// 連擊倍率：min(combo / 3 + 1, 3)。
    static func multiplier(forCombo combo: Int) -> Int {
        min(max(combo, 0) / combosPerMultiplierLevel + 1, maxMultiplier)
    }

    private static func clamped(_ progress: Double) -> Double {
        guard progress.isFinite else { return 0 }
        return min(max(progress, 0), 1)
    }
}
