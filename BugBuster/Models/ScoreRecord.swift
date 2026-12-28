import Foundation

/// 一筆已完成的遊戲成績。
struct ScoreRecord: Codable, Identifiable, Equatable {
    var id = UUID()
    let score: Int
    let date: Date
}
