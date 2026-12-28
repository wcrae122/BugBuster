import SwiftUI

/// 單一洞口：包含洞口外框、內部凹槽、出現的 Emoji 與點擊處理。
struct HoleView: View {
    @Environment(GameState.self) private var game
    let hole: Hole

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let openingInset = side * 0.105

            ZStack {
                // 洞口外框
                RoundedRectangle(cornerRadius: side * 0.27, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [BBTheme.surfaceLight, BBTheme.surface],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                // 內部凹槽
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.black.opacity(0.96), Color(red: 0.02, green: 0.08, blue: 0.06)],
                            center: .center,
                            startRadius: 2,
                            endRadius: side * 0.42
                        )
                    )
                    .padding(openingInset)

                // 有內容時洞口邊緣發光
                Circle()
                    .strokeBorder(
                        activeTint.opacity(isActive ? 0.9 : 0.16),
                        lineWidth: isActive ? 2.5 : 1.2
                    )
                    .padding(openingInset)
                    .shadow(color: isActive ? activeTint.opacity(0.55) : .clear, radius: 8)

                if let emoji {
                    Text(emoji)
                        .font(.system(size: side * 0.52))
                        .shadow(color: activeTint.opacity(0.9), radius: 12)
                        .id(emoji)
                        .transition(.scale(scale: 0.25).combined(with: .opacity))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .animation(.spring(response: 0.32, dampingFraction: 0.62), value: hole.content)
        }
        .aspectRatio(1, contentMode: .fit)
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.05), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .onTapGesture {
            game.tap(hole: hole.id)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint("點兩下敲擊")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            game.tap(hole: hole.id)
        }
    }

    // MARK: - Helpers

    private var isActive: Bool { hole.content != .empty }

    private var emoji: String? {
        switch hole.content {
        case .empty:
            return nil
        case .bug:
            return "🐛"
        case .goldenBug:
            return "🌟"
        case .bomb:
            return "💣"
        }
    }

    private var activeTint: Color {
        switch hole.content {
        case .empty:
            return BBTheme.lime
        case .bug:
            return BBTheme.lime
        case .goldenBug:
            return BBTheme.gold
        case .bomb:
            return BBTheme.danger
        }
    }

    private var accessibilityLabel: String {
        switch hole.content {
        case .empty:
            return "空洞口"
        case .bug:
            return "Bug，基本分 10 分"
        case .goldenBug:
            return "金色 Bug，基本分 50 分"
        case .bomb:
            return "炸彈，會扣 30 分"
        }
    }
}

#Preview("Holes") {
    let game = GameState()
    game._setHoleForTesting(index: 0, content: .bug)
    game._setHoleForTesting(index: 1, content: .goldenBug)
    game._setHoleForTesting(index: 2, content: .bomb)
    return HoleView(hole: game.holes[0])
        .frame(width: 110, height: 110)
        .padding()
        .background(BBBackground())
        .environment(game)
        .preferredColorScheme(.dark)
}
