import Foundation

/// 洞口內可能出現的內容。
enum HoleContent: Equatable {
    case empty
    case bug
    case goldenBug
    case bomb
}

/// 遊戲板上的一個洞口。
struct Hole: Identifiable {
    let id: Int
    var content: HoleContent = .empty
    var expireAt: Date?
}
