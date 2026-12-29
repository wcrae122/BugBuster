import Foundation

/// 遊戲的固定規則與數值。所有公式都放在這裡，讓 State 與測試共用同一份真相。
enum GameConfig {
    // MARK: - 版面

    /// 初始的 3×3 洞口數量。
    static let gridSize = 9
    /// 5×5 版面最多可容納的位置總數（9 個初始洞口 + 16 個可解鎖位置）。
    static let totalSlots = 25
    /// 遊戲板固定為 5 欄，新增位置會出現在中央 3×3 周圍的預留格。
    static let gridColumns = 5
    /// 初始 3×3 洞口置中於 5×5 版面；外圈 16 格為預留位置。
    /// [ 0][ 1][ 2][ 3][ 4]
    /// [ 5][ 6][ 7][ 8][ 9]
    /// [10][11][12][13][14]
    /// [15][16][17][18][19]
    /// [20][21][22][23][24]
    /// 初始解鎖：6,7,8 / 11,12,13 / 16,17,18
    static let initialUnlockedIndices: Set<Int> = [6, 7, 8, 11, 12, 13, 16, 17, 18]
    static let initialHoleCount = 9
    /// 可透過遊戲進程解鎖的新增位置（16 個）。
    static let extraSlotIndices: [Int] = (0..<totalSlots).filter { !initialUnlockedIndices.contains($0) }

    /// 每隔一段隨機時間（8～11 秒）會解鎖一個新增位置，直到 25 個位置全部開啟。
    static let extraHoleDelayRange: ClosedRange<Double> = 8.0...11.0

    // MARK: - 分數與連擊

    static let bugPoints = 10
    static let goldenPoints = 50
    static let bombPenalty = 30
    /// 每 3 連擊提升 1 倍；連擊次數與倍率皆無上限。
    static let combosPerMultiplierLevel = 3

    // MARK: - 難度曲線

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

    // MARK: - 道具

    /// 打倒一般 Bug / 金色 Bug 時，掉落除蟲掃帚的機率。
    static let bugItemDropChance = 0.12
    static let goldenItemDropChance = 0.25
    /// 道具停留在洞口的時間（秒）；過期不會有任何處罰。
    static let itemStayDuration = 2.2

    /// 遊戲迴圈的 tick 間隔（秒）。
    static let tickInterval = 0.1

    // MARK: - 公式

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

    /// 連擊倍率：combo / 3 + 1，無上限。
    /// 例：0→×1、3→×2、6→×3、9→×4、12→×5。
    static func multiplier(forCombo combo: Int) -> Int {
        max(combo, 0) / combosPerMultiplierLevel + 1
    }

    private static func clamped(_ progress: Double) -> Double {
        guard progress.isFinite else { return 0 }
        return min(max(progress, 0), 1)
    }
}
