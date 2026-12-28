import SwiftUI

/// 遊戲 HUD：分數（含 +/− 彈跳）、倒數、連擊倍率與暫停按鈕。
struct HUDView: View {
    @Environment(GameState.self) private var game

    @State private var scoreScale: CGFloat = 1
    @State private var scorePulseToken = 0

    @State private var multiplierScale: CGFloat = 1
    @State private var multiplierPulseToken = 0

    @State private var gainText = ""
    @State private var gainVisible = false
    @State private var gainRise: CGFloat = 0
    @State private var gainOpacity: Double = 1
    @State private var gainToken = 0

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            scoreCard
            timerCard
            multiplierCard
            pauseButton
        }
        .onChange(of: game.score) { oldValue, newValue in
            guard oldValue != newValue else { return }
            pulseScore()
        }
        .onChange(of: game.lastGainToken) { _, _ in
            showGainAnimation()
        }
        .onChange(of: game.multiplier) { oldValue, newValue in
            guard oldValue != newValue else { return }
            pulseMultiplier(increased: newValue > oldValue)
        }
    }

    // MARK: - Cards

    private var scoreCard: some View {
        statCard("分數", tint: BBTheme.lime) {
            Text("\(game.score)")
                .font(.system(size: 26, weight: .black, design: .rounded))
                .foregroundStyle(BBTheme.textPrimary)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.55)
        }
        .scaleEffect(scoreScale)
        .overlay(alignment: .top) {
            if gainVisible {
                Text(gainText)
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(gainText.hasPrefix("-") ? BBTheme.danger : BBTheme.lime)
                    .shadow(color: Color.black.opacity(0.65), radius: 3, y: 1)
                    .offset(y: -16 - gainRise)
                    .opacity(gainOpacity)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    private var timerCard: some View {
        statCard("時間", tint: timerTint) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(game.timeLeft)")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundStyle(timerTint)
                    .contentTransition(.numericText(countsDown: true))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                Text("秒")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(BBTheme.textSecondary)
            }
            .animation(.snappy(duration: 0.25), value: game.timeLeft)
        }
    }

    private var multiplierCard: some View {
        statCard(multiplierTitle, tint: multiplierTint) {
            Text("×\(game.multiplier)")
                .font(.system(size: 26, weight: .black, design: .rounded))
                .foregroundStyle(multiplierTint)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .scaleEffect(multiplierScale)
                .animation(.easeInOut(duration: 0.25), value: game.multiplier)
        }
    }

    private var pauseButton: some View {
        Button {
            game.pause()
        } label: {
            VStack(spacing: 5) {
                Image(systemName: "pause.fill")
                    .font(.system(size: 18, weight: .bold))
                Text("暫停")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
            }
            .foregroundStyle(BBTheme.textPrimary)
            .frame(width: 50, height: 72)
            .background(
                Color.white.opacity(0.07),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(game.phase != .playing)
        .opacity(game.phase == .playing ? 1 : 0.45)
        .accessibilityLabel("暫停遊戲")
    }

    // MARK: - Building blocks

    private func statCard<Content: View>(
        _ title: String,
        tint: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(0.6)
                .foregroundStyle(BBTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            content()
        }
        .frame(maxWidth: .infinity)
        .frame(height: 72)
        .padding(.horizontal, 5)
        .background(
            BBTheme.surface.opacity(0.94),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(tint.opacity(0.24), lineWidth: 1)
        )
    }

    private var timerTint: Color {
        game.timeLeft <= 10 ? BBTheme.danger : BBTheme.textPrimary
    }

    private var multiplierTint: Color {
        switch game.multiplier {
        case 3...:
            return BBTheme.gold
        case 2:
            return BBTheme.teal
        default:
            return BBTheme.textSecondary
        }
    }

    private var multiplierTitle: String {
        game.combo > 0 ? "倍率 · 連擊 \(game.combo)" : "倍率"
    }

    // MARK: - Animations

    private func pulseScore() {
        scorePulseToken += 1
        let token = scorePulseToken

        withAnimation(.spring(response: 0.16, dampingFraction: 0.5)) {
            scoreScale = 1.14
        }

        Task {
            try? await Task.sleep(nanoseconds: 140_000_000)
            guard token == scorePulseToken else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
                scoreScale = 1.0
            }
        }
    }

    private func pulseMultiplier(increased: Bool) {
        multiplierPulseToken += 1
        let token = multiplierPulseToken

        withAnimation(.spring(response: 0.2, dampingFraction: 0.48)) {
            multiplierScale = increased ? 1.32 : 0.9
        }

        Task {
            try? await Task.sleep(nanoseconds: 190_000_000)
            guard token == multiplierPulseToken else { return }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.55)) {
                multiplierScale = 1.0
            }
        }
    }

    private func showGainAnimation() {
        guard game.lastGain != 0 else { return }

        gainToken += 1
        let token = gainToken

        gainText = game.lastGain > 0 ? "+\(game.lastGain)" : "\(game.lastGain)"
        gainRise = 0
        gainOpacity = 1
        gainVisible = true

        withAnimation(.easeOut(duration: 0.85)) {
            gainRise = 38
            gainOpacity = 0
        }

        Task {
            try? await Task.sleep(nanoseconds: 880_000_000)
            guard token == gainToken else { return }
            gainVisible = false
            gainOpacity = 1
        }
    }
}

#Preview("HUD") {
    HUDView()
        .padding(.horizontal, 18)
        .background(BBBackground())
        .environment(GameState())
        .preferredColorScheme(.dark)
}
