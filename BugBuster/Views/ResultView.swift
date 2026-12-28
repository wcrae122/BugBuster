import SwiftUI

/// 結算畫面：本局分數、歷史最高分、是否破紀錄，以及「再玩一次 / 回首頁」。
struct ResultView: View {
    @Environment(GameState.self) private var game
    @Environment(SettingsStore.self) private var settings
    @Environment(ScoreStore.self) private var scores

    @State private var appeared = false
    @State private var badgePulse = false

    var body: some View {
        ZStack {
            BBBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    grabber
                    titleBlock
                    scoreRing
                    recordBadge
                    infoRow
                    actionButtons
                    footnote
                }
                .padding(.horizontal, 24)
                .padding(.top, 10)
                .padding(.bottom, 26)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 18)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.74).delay(0.04)) {
                appeared = true
            }
            if game.isNewRecord {
                withAnimation(.easeInOut(duration: 0.75).repeatForever(autoreverses: true).delay(0.4)) {
                    badgePulse = true
                }
            }
        }
        .onDisappear {
            appeared = false
            badgePulse = false
        }
    }

    // MARK: - Sections

    private var grabber: some View {
        Capsule()
            .fill(Color.white.opacity(0.22))
            .frame(width: 42, height: 5)
            .padding(.top, 2)
    }

    private var titleBlock: some View {
        VStack(spacing: 3) {
            Text("TIME'S UP")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .tracking(3)
                .foregroundStyle(BBTheme.lime)
            Text("時間到！")
                .font(.system(size: 34, weight: .black, design: .rounded))
                .foregroundStyle(BBTheme.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }

    private var scoreRing: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            (game.isNewRecord ? BBTheme.gold : BBTheme.lime).opacity(0.24),
                            BBTheme.surface.opacity(0.45)
                        ],
                        center: .center,
                        startRadius: 8,
                        endRadius: 108
                    )
                )
                .frame(width: 212, height: 212)

            Circle()
                .strokeBorder(
                    (game.isNewRecord ? BBTheme.gold : BBTheme.lime).opacity(0.4),
                    style: StrokeStyle(lineWidth: 2, dash: [7, 9])
                )
                .frame(width: 212, height: 212)
                .rotationEffect(.degrees(appeared ? 0 : -50))

            VStack(spacing: 0) {
                Text("本局分數")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(BBTheme.textSecondary)
                    .tracking(1.5)
                Text("\(game.score)")
                    .font(.system(size: 68, weight: .black, design: .rounded))
                    .foregroundStyle(game.isNewRecord ? BBTheme.gold : BBTheme.textPrimary)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .padding(.horizontal, 18)
                Text("分")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(BBTheme.textSecondary)
            }
        }
        .scaleEffect(appeared ? 1 : 0.82)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("本局分數 \(game.score) 分")
    }

    @ViewBuilder
    private var recordBadge: some View {
        if game.isNewRecord {
            HStack(spacing: 6) {
                Image(systemName: "star.fill")
                Text("新紀錄！")
            }
            .font(.system(size: 16, weight: .heavy, design: .rounded))
            .foregroundStyle(BBTheme.ink)
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .background(
                LinearGradient(
                    colors: [BBTheme.gold, BBTheme.lime],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                in: Capsule()
            )
            .shadow(color: BBTheme.gold.opacity(0.4), radius: 14, y: 5)
            .scaleEffect(badgePulse ? 1.06 : 1.0)
            .accessibilityLabel("新紀錄")
        } else {
            Text("歷史最高 \(scores.best) 分，再挑戰一次吧！")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(BBTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    private var infoRow: some View {
        HStack(spacing: 10) {
            ResultInfoCard(
                icon: "trophy.fill",
                title: "歷史最高",
                value: "\(scores.best) 分",
                tint: BBTheme.gold
            )
            ResultInfoCard(
                icon: "clock.fill",
                title: "本局時長",
                value: "\(settings.duration) 秒",
                tint: BBTheme.teal
            )
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 11) {
            Button {
                game.replay()
            } label: {
                Label("再玩一次", systemImage: "arrow.counterclockwise")
            }
            .buttonStyle(BBPrimaryButtonStyle())
            .accessibilityHint("不回首頁，直接開始新的一局")

            Button {
                game.quitToHome()
            } label: {
                Label("回首頁", systemImage: "house.fill")
            }
            .buttonStyle(BBSecondaryButtonStyle())
        }
        .padding(.top, 4)
    }

    private var footnote: some View {
        HStack(spacing: 5) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(BBTheme.teal)
            Text("成績已儲存，排行榜只保留前 10 名")
        }
        .font(.system(size: 12, weight: .semibold, design: .rounded))
        .foregroundStyle(BBTheme.textSecondary)
    }
}

private struct ResultInfoCard: View {
    let icon: String
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(tint)
            Text(title)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(BBTheme.textSecondary)
                .tracking(0.8)
            Text(value)
                .font(.system(size: 21, weight: .heavy, design: .rounded))
                .foregroundStyle(BBTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(
            BBTheme.surface.opacity(0.86),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(tint.opacity(0.2), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Preview

#Preview("Result") {
    ResultView()
        .environment(PreviewFixtures.game(score: 360, combo: 0, timeLeft: 0, isPlaying: false, suite: "preview.result"))
        .environment(PreviewFixtures.settings(suite: "preview.result"))
        .environment(PreviewFixtures.scores(suite: "preview.result", values: [180, 120]))
}
