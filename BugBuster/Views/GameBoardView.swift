import SwiftUI

/// 5×5 遊戲板：中央 3×3 的 9 個洞口，外圈 16 個預留位置會隨遊戲進程隨機解鎖。
struct GameBoardView: View {
    @Environment(GameState.self) private var game

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: 8),
        count: GameConfig.gridColumns
    )

    var body: some View {
        VStack(spacing: 8) {
            boardHeader

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(game.holes) { hole in
                    HoleView(hole: hole)
                }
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
        .accessibilityLabel("五乘五遊戲板，已解鎖 \(game.unlockedHoleCount) 個位置")
    }

    private var boardHeader: some View {
        HStack(spacing: 8) {
            Label("洞口 \(game.unlockedHoleCount) / \(GameConfig.totalSlots)", systemImage: "square.grid.3x3.fill")
                .foregroundStyle(BBTheme.textSecondary)

            Spacer(minLength: 4)

            if game.addedHoleCount > 0 {
                Text("＋\(game.addedHoleCount) 新增")
                    .foregroundStyle(BBTheme.lime)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(BBTheme.lime.opacity(0.12), in: Capsule())
                    .overlay(Capsule().strokeBorder(BBTheme.lime.opacity(0.24), lineWidth: 1))
            } else {
                Text("等待新洞口…")
                    .foregroundStyle(BBTheme.textSecondary.opacity(0.8))
            }
        }
        .font(.system(size: 11, weight: .bold, design: .rounded))
        .padding(.horizontal, 4)
        .animation(.easeInOut(duration: 0.25), value: game.addedHoleCount)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Game Board") {
    let game = GameState()
    game._loadPreviewState(score: 180, combo: 4, timeLeft: 42, isPlaying: true)
    return GameBoardView()
        .padding(20)
        .background(BBBackground())
        .environment(game)
        .preferredColorScheme(.dark)
}
