import Foundation

/// 一局遊戲目前所處的階段。
enum GamePhase: Equatable {
    case ready
    case playing
    case paused
    case gameOver
}
