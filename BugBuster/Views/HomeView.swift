import SwiftUI

// MARK: - Design System

/// BugBuster 的共用色票。
enum BBTheme {
    static let ink = Color(red: 0.02, green: 0.06, blue: 0.05)
    static let backgroundTop = Color(red: 0.03, green: 0.08, blue: 0.07)
    static let backgroundBottom = Color(red: 0.04, green: 0.11, blue: 0.09)
    static let surface = Color(red: 0.08, green: 0.17, blue: 0.14)
    static let surfaceLight = Color(red: 0.12, green: 0.24, blue: 0.20)
    static let lime = Color(red: 0.72, green: 1.00, blue: 0.36)
    static let teal = Color(red: 0.27, green: 0.85, blue: 0.70)
    static let gold = Color(red: 1.00, green: 0.82, blue: 0.28)
    static let danger = Color(red: 1.00, green: 0.36, blue: 0.36)
    static let textPrimary = Color(red: 0.96, green: 0.98, blue: 0.94)
    static let textSecondary = Color(red: 0.62, green: 0.72, blue: 0.66)
}

/// 全 App 共用的深綠色漸層背景。
struct BBBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [BBTheme.backgroundTop, BBTheme.backgroundBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(BBTheme.lime.opacity(0.14))
                .frame(width: 320, height: 320)
                .blur(radius: 100)
                .offset(x: -170, y: -270)
            Circle()
                .fill(BBTheme.teal.opacity(0.13))
                .frame(width: 340, height: 340)
                .blur(radius: 110)
                .offset(x: 180, y: 300)
            Circle()
                .fill(BBTheme.gold.opacity(0.06))
                .frame(width: 220, height: 220)
                .blur(radius: 80)
                .offset(x: 130, y: -130)
        }
        .ignoresSafeArea()
    }
}

/// 主要行動按鈕：螢光綠到青綠的漸層膠囊。
struct BBPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 19, weight: .heavy, design: .rounded))
            .foregroundStyle(BBTheme.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(
                LinearGradient(
                    colors: [BBTheme.lime, BBTheme.teal],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
            )
            .shadow(color: BBTheme.lime.opacity(0.26), radius: 16, y: 8)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// 次要行動按鈕：深色底、細邊框。
struct BBSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .bold, design: .rounded))
            .foregroundStyle(BBTheme.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                BBTheme.surface.opacity(0.95),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - HomeView

struct HomeView: View {
    @Environment(GameState.self) private var game
    @Environment(SettingsStore.self) private var settings
    @Environment(ScoreStore.self) private var scores

    @State private var showTutorial = false
    @State private var showLeaderboard = false
    @State private var showSettings = false
    @State private var floatBug = false

    var body: some View {
        @Bindable var game = game

        ZStack {
            BBBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    heroTitle
                    mascotCard
                    statsRow
                    startButton
                    secondaryButtons
                    footerNote
                }
                .padding(.horizontal, 22)
                .padding(.top, 12)
                .padding(.bottom, 26)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: $game.isPlayingCover) {
            GameView()
                .environment(game)
                .environment(settings)
                .environment(scores)
        }
        .sheet(isPresented: $showTutorial, onDismiss: {
            settings.hasSeenTutorial = true
        }) {
            TutorialView()
                .environment(settings)
        }
        .sheet(isPresented: $showLeaderboard) {
            LeaderboardView()
                .environment(scores)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environment(settings)
        }
        .onAppear {
            if !settings.hasSeenTutorial {
                showTutorial = true
            }
            if !floatBug {
                withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                    floatBug = true
                }
            }
        }
    }

    // MARK: Sections

    private var heroTitle: some View {
        VStack(spacing: 0) {
            Text("BUG")
                .font(.system(size: 60, weight: .black, design: .rounded))
                .foregroundStyle(BBTheme.textPrimary)
                .tracking(2)
            Text("BUSTER")
                .font(.system(size: 60, weight: .black, design: .rounded))
                .foregroundStyle(BBTheme.lime)
                .tracking(2)
                .shadow(color: BBTheme.lime.opacity(0.35), radius: 18, y: 4)
            Text("Bug 殲滅戰")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(BBTheme.textSecondary)
                .tracking(5)
                .padding(.top, 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("BugBuster，Bug 殲滅戰")
        .accessibilityAddTraits(.isHeader)
    }

    private var mascotCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [BBTheme.surfaceLight, BBTheme.surface],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // 標靶裝飾
            Circle()
                .stroke(BBTheme.lime.opacity(0.07), lineWidth: 20)
                .frame(width: 164, height: 164)
                .offset(x: -104, y: floatBug ? -6 : 6)
            Circle()
                .stroke(
                    BBTheme.lime.opacity(0.20),
                    style: StrokeStyle(lineWidth: 2, dash: [5, 7])
                )
                .frame(width: 198, height: 198)
                .offset(x: -104, y: floatBug ? 4 : -4)

            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(BBTheme.lime.opacity(0.13))
                        .frame(width: 106, height: 106)
                    Text("🐛")
                        .font(.system(size: 74))
                        .rotationEffect(.degrees(floatBug ? -7 : 6))
                        .offset(y: floatBug ? -6 : 6)
                        .shadow(color: BBTheme.lime.opacity(0.45), radius: 14)
                }
                .frame(width: 108, height: 120)

                VStack(alignment: .leading, spacing: 7) {
                    Text("今天，消滅幾隻？")
                        .font(.system(size: 21, weight: .heavy, design: .rounded))
                        .foregroundStyle(BBTheme.textPrimary)
                        .minimumScaleFactor(0.8)
                        .lineLimit(1)
                    Text("敲中就得分，連擊再加倍。\n看到炸彈，千萬別手滑！")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(BBTheme.textSecondary)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 16)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 178)
        .overlay(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .strokeBorder(BBTheme.lime.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.28), radius: 20, y: 12)
    }

    private var statsRow: some View {
        HStack(spacing: 10) {
            HomeStatPill(
                icon: "trophy.fill",
                title: "歷史最高",
                value: "\(scores.best) 分",
                tint: BBTheme.gold
            )
            HomeStatPill(
                icon: "clock.fill",
                title: "本局時長",
                value: "\(settings.duration) 秒",
                tint: BBTheme.teal
            )
        }
    }

    private var startButton: some View {
        Button {
            game.startGame()
        } label: {
            Label("開始殲滅", systemImage: "play.fill")
        }
        .buttonStyle(BBPrimaryButtonStyle())
        .accessibilityHint("開始一局 \(settings.duration) 秒的遊戲")
    }

    private var secondaryButtons: some View {
        HStack(spacing: 10) {
            HomeSecondaryButton(title: "教學", icon: "book.fill", tint: BBTheme.teal) {
                showTutorial = true
            }
            HomeSecondaryButton(title: "排行榜", icon: "trophy.fill", tint: BBTheme.gold) {
                showLeaderboard = true
            }
            HomeSecondaryButton(title: "設定", icon: "gearshape.fill", tint: BBTheme.lime) {
                showSettings = true
            }
        }
    }

    private var footerNote: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "bolt.fill")
                .foregroundStyle(BBTheme.lime)
            Text("連續命中 3 次 → ×2，6 次 → ×3（上限）")
                .multilineTextAlignment(.center)
        }
        .font(.system(size: 12, weight: .semibold, design: .rounded))
        .foregroundStyle(BBTheme.textSecondary)
    }
}

// MARK: - Supporting Views

private struct HomeStatPill: View {
    let icon: String
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.14), in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(BBTheme.textSecondary)
                Text(value)
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundStyle(BBTheme.textPrimary)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .frame(height: 62)
        .background(BBTheme.surface.opacity(0.82), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(tint.opacity(0.18), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}

private struct HomeSecondaryButton: View {
    let title: String
    let icon: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(BBTheme.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 78)
            .background(
                BBTheme.surface.opacity(0.9),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.09), lineWidth: 1)
            )
        }
        .buttonStyle(HomeTileButtonStyle())
    }
}

private struct HomeTileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Preview

#Preview("Home") {
    HomeView()
        .environment(GameState())
        .environment(PreviewFixtures.settings(suite: "preview.home"))
        .environment(PreviewFixtures.scores(suite: "preview.home", values: []))
}
