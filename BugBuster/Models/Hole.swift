import Foundation

/// 洞口內可能出現的內容。
enum HoleContent: Equatable {
    case empty
    case bug
    case goldenBug
    case bomb
    case item
}

/// 打倒 Bug 後有機率掉落的道具。
enum ItemType: String, Equatable, CaseIterable {
    /// 除蟲掃帚：清除所有「新增」的洞口，讓版面回到 3×3。
    case broom

    var emoji: String {
        switch self {
        case .broom:
            return "🧹"
        }
    }

    var title: String {
        switch self {
        case .broom:
            return "除蟲掃帚"
        }
    }

    var detail: String {
        switch self {
        case .broom:
            return "清除所有新增洞口"
        }
    }
}

/// 遊戲板上的一個位置（洞口或尚未解鎖的預留位置）。
struct Hole: Identifiable {
    let id: Int
    var content: HoleContent = .empty
    var expireAt: Date?
    var item: ItemType?
    var isUnlocked: Bool = true
}
