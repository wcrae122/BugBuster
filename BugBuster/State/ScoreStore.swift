import Foundation
import Observation

/// 前 10 名成績排行榜，以 JSON 編碼持久化在 UserDefaults。
@Observable
final class ScoreStore {
    static let maxRecords = 10
    static let defaultStorageKey = "bugbuster.scores.v1"

    /// 由高到低排序，最多 10 筆。
    private(set) var records: [ScoreRecord] = []

    /// 歷史最高分；尚無紀錄時為 0。
    var best: Int { records.first?.score ?? 0 }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let storageKey: String

    init(defaults: UserDefaults = .standard, storageKey: String = ScoreStore.defaultStorageKey) {
        self.defaults = defaults
        self.storageKey = storageKey

        guard
            let data = defaults.data(forKey: storageKey),
            let decoded = try? JSONDecoder().decode([ScoreRecord].self, from: data)
        else {
            records = []
            return
        }

        records = Self.topTen(from: decoded)
    }

    /// 加入一筆成績，重新排序、只保留前 10 名，並立即存檔。
    func add(_ score: Int) {
        let safeScore = max(0, score)
        records.append(ScoreRecord(score: safeScore, date: Date()))
        records = Self.topTen(from: records)
        save()
    }

    // MARK: - Private

    /// 分數高者在前；同分時較早達成的紀錄在前，確保排序穩定。
    private static func topTen(from list: [ScoreRecord]) -> [ScoreRecord] {
        let sorted = list.sorted { lhs, rhs in
            if lhs.score != rhs.score {
                return lhs.score > rhs.score
            }
            return lhs.date < rhs.date
        }
        return Array(sorted.prefix(maxRecords))
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(records) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
