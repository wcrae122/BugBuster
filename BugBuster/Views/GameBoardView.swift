import SwiftUI

/// 3×3 遊戲板：以 LazyVGrid 排列 9 個洞口。
struct GameBoardView: View {
    @Environment(GameState.self) private var game

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: 12),
        count: 3
    )

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(game.holes) { hole in
                HoleView(hole: hole)
            }
        }
        .padding(14)
        .background(
            LinearGradient(
                colors: [BBTheme.ink.opacity(0.92), BBTheme.surface.opacity(0.72)],
                startPoint: .top,
                endPoint: .bottom
            ),
            in: RoundedRectangle(cornerRadius: 32, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .strokeBorder(BBTheme.lime.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.38), radius: 24, y: 14)
        .frame(maxWidth: 500)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("九宮格遊戲板")
    }
}

#Preview("Game Board") {
    let game = GameState()
    game._setHoleForTesting(index: 0, content: .bug)
    game._setHoleForTesting(index: 4, content: .goldenBug)
    game._setHoleForTesting(index: 8, content: .bomb)
    return GameBoardView()
        .padding(20)
        .background(BBBackground())
        .environment(game)
        .preferredColorScheme(.dark)
}
