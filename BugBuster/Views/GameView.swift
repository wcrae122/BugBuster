import SwiftUI

/// 遊戲進行畫面：HUD + 遊戲板 + 連擊提示 + 暫停遮罩，時間到以 sheet 顯示 ResultView。
struct GameView: View {
    @Environment(GameState.self) private var game
    @Environment(SettingsStore.self) private var settings
    @Environment(ScoreStore.self) private var scores
    @Environment(\.scenePhase) private var scenePhase

    @State private var comboToast: String?
    @State private var comboToastToken = 0
    @State private var comboToastTask: Task<Void, Never>?

    @State private var announcementText: String?
    @State private var announcementKind: GameAnnouncement.Kind = .newHole
    @State private var announcementToken = 0
    @State private var announcementTask: Task<Void, Never>?

    @State private var boardShake: CGFloat = 0
    @State private var shakeToken = 0

    var body: some View {
        @Bindable var game = game

        ZStack {
            GardenBackdrop(
                imageName: "GardenScene",
                imageOpacity: 0.46,
                scrimTop: 0.64,
                scrimBottom: 0.86
            )

            VStack(spacing: 10) {
                HUDView()

                Spacer(minLength: 6)

                GameBoardView()
                    .offset(x: boardShake)
                    .rotationEffect(.degrees(Double(boardShake) * 0.12))

                Spacer(minLength: 6)

                ruleLegend
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 8)

            // 連擊倍率提示（「連擊 ×2！」）顯示在右下角，不遮住遊戲板。
            Text(comboToast ?? "")
                .font(.system(size: 30, weight: .black, design: .rounded))
                .foregroundStyle(BBTheme.gold)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(BBTheme.gold.opacity(0.65), lineWidth: 1.5)
                )
                .shadow(color: BBTheme.gold.opacity(0.4), radius: 20)
                .padding(.trailing, 18)
                .padding(.bottom, 86)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .scaleEffect(comboToast == nil ? 0.6 : 1)
                .opacity(comboToast == nil ? 0 : 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            if let announcementText {
                VStack {
                    Text(announcementText)
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(announcementColor)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder(announcementColor.opacity(0.6), lineWidth: 1.2)
                        )
                        .shadow(color: announcementColor.opacity(0.35), radius: 16, y: 6)
                    Spacer()
                }
                .padding(.top, 98)
                .transition(.move(edge: .top).combined(with: .opacity))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }

            // 左下角連擊圖示：顯示目前連擊次數與倍率。
            ComboBadgeView()
                .padding(.leading, 18)
                .padding(.bottom, 86)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .allowsHitTesting(false)
                .zIndex(1)

            if game.phase == .paused {
                PauseOverlayView()
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .zIndex(2)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: game.phase)
        .preferredColorScheme(.dark)
        .interactiveDismissDisabled()
        .sheet(isPresented: $game.showResult) {
            ResultView()
                .environment(game)
                .environment(settings)
                .environment(scores)
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
                .presentationCornerRadius(32)
                .interactiveDismissDisabled()
        }
        .onChange(of: game.multiplier) { oldValue, newValue in
            if newValue > oldValue, newValue > 1 {
                showComboToast(multiplier: newValue)
            }
        }
        .onChange(of: game.announcement) { _, newValue in
            if let newValue {
                showAnnouncement(newValue)
            }
        }
        .onChange(of: game.lastHit?.id) { _, _ in
            if game.lastHit?.kind == .bomb {
                shakeBoard()
            }
        }
        .onChange(of: game.phase) { _, newPhase in
            if newPhase == .gameOver {
                comboToastTask?.cancel()
                comboToast = nil
                announcementTask?.cancel()
                announcementText = nil
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase != .active, game.phase == .playing {
                game.pause()
            }
        }
        .onDisappear {
            comboToastTask?.cancel()
            announcementTask?.cancel()
        }
    }

    // MARK: - Sections

    private var ruleLegend: some View {
        VStack(spacing: 6) {
            HStack(spacing: 16) {
                legendItem(emoji: "🐛", text: "+10")
                legendItem(emoji: "🌟", text: "+50")
                legendItem(emoji: "💣", text: "−30")
            }

            HStack(spacing: 5) {
                Text("🧹")
                    .font(.system(size: 13))
                Text("打倒蟲蟲有機率掉落掃帚，點擊可清除新增洞口")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(BBTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            Color.white.opacity(0.05),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("基本分：Bug 加 10 分，金色 Bug 加 50 分，炸彈扣 30 分。打倒蟲蟲有機率掉落除蟲掃帚，點擊可隨機清除 1 個新增洞口。")
    }

    private func legendItem(emoji: String, text: String) -> some View {
        HStack(spacing: 4) {
            Text(emoji)
                .font(.system(size: 14))
            Text(text)
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundStyle(BBTheme.textSecondary)
        }
    }

    // MARK: - Combo toast

    private func showComboToast(multiplier: Int) {
        comboToastTask?.cancel()
        comboToastToken += 1
        let token = comboToastToken

        withAnimation(.spring(response: 0.36, dampingFraction: 0.62)) {
            comboToast = "連擊 ×\(multiplier)！"
        }

        comboToastTask = Task {
            try? await Task.sleep(nanoseconds: 900_000_000)
            guard !Task.isCancelled, token == comboToastToken else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                comboToast = nil
            }
        }
    }

    // MARK: - Board announcement

    private var announcementColor: Color {
        announcementKind == .newHole ? BBTheme.lime : BBTheme.teal
    }

    private func showAnnouncement(_ announcement: GameAnnouncement) {
        announcementTask?.cancel()
        announcementToken += 1
        let token = announcementToken
        announcementKind = announcement.kind

        withAnimation(.spring(response: 0.36, dampingFraction: 0.68)) {
            announcementText = announcement.text
        }

        announcementTask = Task {
            try? await Task.sleep(nanoseconds: 1_350_000_000)
            guard !Task.isCancelled, token == announcementToken else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                announcementText = nil
            }
        }
    }

    // MARK: - Board shake

    private func shakeBoard() {
        shakeToken += 1
        let token = shakeToken

        Task {
            let offsets: [CGFloat] = [9, -7, 5, -3, 0]
            let sleeps: [UInt64] = [45_000_000, 50_000_000, 55_000_000, 60_000_000]

            for (index, offset) in offsets.enumerated() {
                guard token == shakeToken else { return }
                withAnimation(.linear(duration: 0.055)) {
                    boardShake = offset
                }
                if index < sleeps.count {
                    try? await Task.sleep(nanoseconds: sleeps[index])
                }
            }
        }
    }
}

// MARK: - Combo Badge

/// 左下角的連擊圖示：火焰 icon + 連擊次數 + 目前倍率。
private struct ComboBadgeView: View {
    @Environment(GameState.self) private var game

    @State private var scale: CGFloat = 1
    @State private var pulseToken = 0

    private var isActive: Bool { game.combo > 0 }

    private var tint: Color {
        switch game.multiplier {
        case 3...:
            return BBTheme.gold
        case 2:
            return BBTheme.teal
        default:
            return BBTheme.lime
        }
    }

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill((isActive ? BBTheme.gold : BBTheme.textSecondary).opacity(isActive ? 0.2 : 0.08))
                    .frame(width: 34, height: 34)
                Image(systemName: "flame.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(isActive ? BBTheme.gold : BBTheme.textSecondary)
            }

            VStack(alignment: .leading, spacing: 0) {
                Text("連擊")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(BBTheme.textSecondary)

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(game.combo)")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundStyle(isActive ? BBTheme.textPrimary : BBTheme.textSecondary.opacity(0.75))
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)

                    Text("×\(game.multiplier)")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(isActive ? tint : BBTheme.textSecondary.opacity(0.7))
                }
                .animation(.snappy(duration: 0.25), value: game.multiplier)
            }
        }
        .padding(.leading, 8)
        .padding(.trailing, 13)
        .padding(.vertical, 6)
        .background(BBTheme.ink.opacity(0.8), in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(tint.opacity(isActive ? 0.6 : 0.15), lineWidth: 1.2)
        )
        .shadow(color: tint.opacity(isActive ? 0.28 : 0), radius: 12, y: 5)
        .scaleEffect(scale)
        .onChange(of: game.combo) { oldValue, newValue in
            guard oldValue != newValue else { return }
            pulse(increased: newValue > oldValue)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("連擊 \(game.combo)，倍率 \(game.multiplier) 倍")
    }

    private func pulse(increased: Bool) {
        pulseToken += 1
        let token = pulseToken

        withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) {
            scale = increased ? 1.16 : 0.9
        }

        Task {
            try? await Task.sleep(nanoseconds: 160_000_000)
            guard token == pulseToken else { return }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.56)) {
                scale = 1
            }
        }
    }
}

// MARK: - Pause Overlay

private struct PauseOverlayView: View {
    @Environment(GameState.self) private var game

    var body: some View {
        ZStack {
            Color.black.opacity(0.64)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(BBTheme.lime.opacity(0.14))
                        .frame(width: 82, height: 82)
                    Image(systemName: "pause.fill")
                        .font(.system(size: 30, weight: .black))
                        .foregroundStyle(BBTheme.lime)
                }

                Text("遊戲暫停")
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(BBTheme.textPrimary)

                VStack(spacing: 10) {
                    Button {
                        game.resume()
                    } label: {
                        Label("繼續", systemImage: "play.fill")
                    }
                    .buttonStyle(BBPrimaryButtonStyle())

                    Button {
                        game.quitToHome()
                    } label: {
                        Label("離開", systemImage: "house.fill")
                    }
                    .buttonStyle(BBSecondaryButtonStyle())
                }
                .padding(.top, 6)
            }
            .padding(24)
            .frame(maxWidth: 340)
            .background(
                LinearGradient(
                    colors: [BBTheme.surfaceLight, BBTheme.surface],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 32, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .strokeBorder(BBTheme.lime.opacity(0.22), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.5), radius: 30, y: 16)
            .padding(.horizontal, 24)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }
}

// MARK: - Preview

#Preview("Game") {
    GameView()
        .environment(PreviewFixtures.game(score: 180, combo: 4, timeLeft: 42, isPlaying: true, suite: "preview.game"))
}
