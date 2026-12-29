import SwiftUI

/// 單一位置：未解鎖時顯示虛線預留格；解鎖後顯示洞口、內容、點擊處理與命中特效。
struct HoleView: View {
    @Environment(GameState.self) private var game
    let hole: Hole

    @State private var burst: HitBurst?
    @State private var burstTask: Task<Void, Never>?

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)

            ZStack {
                if hole.isUnlocked {
                    unlockedHole(side: side)
                        .transition(.scale(scale: 0.55).combined(with: .opacity))
                } else {
                    lockedSlot(side: side)
                        .transition(.opacity)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .animation(.spring(response: 0.42, dampingFraction: 0.64), value: hole.isUnlocked)
            .animation(.spring(response: 0.32, dampingFraction: 0.62), value: hole.content)
        }
        .aspectRatio(1, contentMode: .fit)
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            if let burst {
                HitBurstView(burst: burst)
                    .id(burst.id)
                    .allowsHitTesting(false)
            }
        }
        .zIndex(burst == nil ? 0 : 10)
        .onTapGesture {
            handleTap()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(hole.isUnlocked ? "點兩下敲擊" : "尚未解鎖")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            handleTap()
        }
        .onDisappear {
            burstTask?.cancel()
        }
    }

    // MARK: - Board pieces

    @ViewBuilder
    private func unlockedHole(side: CGFloat) -> some View {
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
        .overlay(
            RoundedRectangle(cornerRadius: side * 0.27, style: .continuous)
                .strokeBorder(Color.white.opacity(0.05), lineWidth: 1)
        )
    }

    private func lockedSlot(side: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: side * 0.27, style: .continuous)
                .fill(Color.white.opacity(0.022))

            RoundedRectangle(cornerRadius: side * 0.27, style: .continuous)
                .strokeBorder(
                    Color.white.opacity(0.11),
                    style: StrokeStyle(lineWidth: 1.2, dash: [4, 5])
                )

            Image(systemName: "plus")
                .font(.system(size: side * 0.2, weight: .bold))
                .foregroundStyle(Color.white.opacity(0.15))
        }
    }

    // MARK: - Tap & effects

    private func handleTap() {
        guard hole.isUnlocked, hole.content != .empty, game.phase == .playing else { return }

        let tappedContent = hole.content
        game.tap(hole: hole.id)
        triggerBurst(for: tappedContent)
    }

    private func triggerBurst(for content: HoleContent) {
        let kind: BurstKind
        switch content {
        case .bug:
            kind = .bug
        case .goldenBug:
            kind = .golden
        case .bomb:
            kind = .bomb
        case .item:
            kind = .item
        case .empty:
            return
        }

        burstTask?.cancel()
        let newBurst = HitBurst(kind: kind, startedAt: Date())
        burst = newBurst
        let burstID = newBurst.id

        burstTask = Task {
            try? await Task.sleep(nanoseconds: 1_050_000_000)
            guard !Task.isCancelled, burst?.id == burstID else { return }
            burst = nil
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
        case .item:
            return hole.item?.emoji ?? "🧹"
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
        case .item:
            return BBTheme.teal
        }
    }

    private var accessibilityLabel: String {
        guard hole.isUnlocked else { return "尚未解鎖的位置" }

        switch hole.content {
        case .empty:
            return "空洞口"
        case .bug:
            return "Bug，基本分 10 分"
        case .goldenBug:
            return "金色 Bug，基本分 50 分"
        case .bomb:
            return "炸彈，會扣 30 分"
        case .item:
            let item = hole.item ?? .broom
            return "道具，\(item.title)，\(item.detail)"
        }
    }
}

// MARK: - Hit Burst Models

private enum BurstKind: Equatable {
    case bug
    case golden
    case bomb
    case item
}

private struct HitBurst: Identifiable, Equatable {
    let id = UUID()
    let kind: BurstKind
    let startedAt: Date
}

// MARK: - Hit Burst Canvas

/// 以 Canvas 手繪的粒子爆炸：一般蟲濺汁、金色蟲星星爆炸、炸彈爆炸、道具閃光。
private struct HitBurstView: View {
    let burst: HitBurst

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let elapsed = max(0, timeline.date.timeIntervalSince(burst.startedAt))
                draw(context: &context, size: size, elapsed: elapsed)
            }
        }
        .frame(width: 200, height: 200)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Dispatch

    private func draw(context: inout GraphicsContext, size: CGSize, elapsed: TimeInterval) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)

        switch burst.kind {
        case .bug:
            drawBugSplash(context: &context, center: center, elapsed: elapsed, duration: 0.62)
        case .golden:
            drawGoldenStars(context: &context, center: center, elapsed: elapsed, duration: 0.95)
        case .bomb:
            drawBombExplosion(context: &context, center: center, elapsed: elapsed, duration: 0.9)
        case .item:
            drawItemSparkle(context: &context, center: center, elapsed: elapsed, duration: 0.8)
        }
    }

    // MARK: Bug — lime splash

    private func drawBugSplash(context: inout GraphicsContext, center: CGPoint, elapsed: TimeInterval, duration: TimeInterval) {
        guard elapsed < duration else { return }
        let p = CGFloat(elapsed / duration)
        let eased = 1 - pow(1 - p, 3)

        // 白色閃光
        if p < 0.3 {
            let flash = p / 0.3
            let radius = 16 + 24 * flash
            fillCircle(context: &context, center: center, radius: radius, color: Color.white.opacity((1 - flash) * 0.55))
        }

        // 擴散圓環
        let ringRadius = 12 + 62 * eased
        strokeCircle(
            context: &context,
            center: center,
            radius: ringRadius,
            color: BBTheme.lime.opacity((1 - p) * 0.85),
            lineWidth: 1 + 4 * (1 - p)
        )

        // 綠色汁液飛濺
        for index in 0..<12 {
            let seed = index + 1
            let angle = CGFloat(index) / 12 * 2 * .pi + unit(seed) * 0.7
            let speed = 42 + unit(seed + 31) * 58
            let gravity = 120 * p * p
            let point = CGPoint(
                x: center.x + cos(angle) * speed * eased,
                y: center.y + sin(angle) * speed * eased + gravity
            )
            let radius = max(0, (1 - p) * (3.2 + unit(seed + 67) * 4.8))
            guard radius > 0.25 else { continue }

            let color: Color
            switch index % 3 {
            case 0: color = BBTheme.lime
            case 1: color = BBTheme.teal
            default: color = Color.white
            }
            fillCircle(context: &context, center: point, radius: radius, color: color.opacity(1 - p * 0.65))
        }
    }

    // MARK: Golden — star explosion

    private func drawGoldenStars(context: inout GraphicsContext, center: CGPoint, elapsed: TimeInterval, duration: TimeInterval) {
        guard elapsed < duration else { return }
        let p = CGFloat(elapsed / duration)
        let eased = 1 - pow(1 - p, 3)

        // 中央金色閃光
        if p < 0.38 {
            let flash = p / 0.38
            let radius = 22 + 44 * flash
            fillCircle(context: &context, center: center, radius: radius, color: BBTheme.gold.opacity((1 - flash) * 0.45))
            fillCircle(context: &context, center: center, radius: radius * 0.45, color: Color.white.opacity((1 - flash) * 0.75))
        }

        // 金色衝擊環
        let ringRadius = 14 + 68 * eased
        strokeCircle(
            context: &context,
            center: center,
            radius: ringRadius,
            color: BBTheme.gold.opacity((1 - p) * 0.9),
            lineWidth: 1.5 + 4 * (1 - p)
        )

        // 中央大星星，先放大再縮小淡出
        let centerStarScale = CGFloat(sin(Double(min(p / 0.55, 1)) * .pi))
        if centerStarScale > 0.02 {
            let star = starPath(
                center: center,
                outerRadius: 26 * centerStarScale,
                innerRadius: 26 * centerStarScale * 0.42,
                points: 5,
                rotation: p * 1.6
            )
            context.fill(star, with: .color(Color.white.opacity(0.85 * (1 - p))))
        }

        // 向外炸開的星星
        for index in 0..<16 {
            let seed = index + 3
            let angle = CGFloat(index) / 16 * 2 * .pi + unit(seed) * 0.45
            let distance = (26 + unit(seed + 41) * 62) * eased
            let gravity = 26 * p * p
            let point = CGPoint(
                x: center.x + cos(angle) * distance,
                y: center.y + sin(angle) * distance + gravity
            )
            let outer = max(0, (1 - p * 0.85) * (7 + unit(seed + 83) * 7.5))
            guard outer > 0.4 else { continue }

            let rotation = unit(seed + 17) * 2 * .pi + p * (index % 2 == 0 ? 4.5 : -4.0)
            let star = starPath(
                center: point,
                outerRadius: outer,
                innerRadius: outer * 0.42,
                points: 5,
                rotation: rotation
            )
            let color: Color
            switch index % 3 {
            case 0: color = BBTheme.gold
            case 1: color = Color(red: 1.0, green: 0.95, blue: 0.62)
            default: color = Color.white
            }
            context.fill(star, with: .color(color.opacity(1 - p * 0.55)))
        }

        // 細小金色火花
        for index in 0..<14 {
            let seed = index + 101
            let angle = unit(seed) * 2 * .pi
            let distance = (16 + unit(seed + 13) * 82) * eased
            let point = CGPoint(
                x: center.x + cos(angle) * distance,
                y: center.y + sin(angle) * distance + 34 * p * p
            )
            let radius = max(0, (1 - p) * (1.4 + unit(seed + 59) * 2.2))
            fillCircle(context: &context, center: point, radius: radius, color: BBTheme.gold.opacity(1 - p * 0.5))
        }
    }

    // MARK: Bomb — fiery explosion + smoke

    private func drawBombExplosion(context: inout GraphicsContext, center: CGPoint, elapsed: TimeInterval, duration: TimeInterval) {
        guard elapsed < duration else { return }
        let p = CGFloat(elapsed / duration)
        let eased = 1 - pow(1 - p, 3)

        // 黑煙先畫，讓火花疊在上層
        for index in 0..<9 {
            let seed = index + 211
            let angle = unit(seed) * 2 * .pi
            let distance = (16 + unit(seed + 7) * 46) * eased
            let rise = 26 * p
            let point = CGPoint(
                x: center.x + cos(angle) * distance,
                y: center.y + sin(angle) * distance - rise
            )
            let radius = (9 + unit(seed + 29) * 12) * (0.55 + p * 0.95)
            fillCircle(
                context: &context,
                center: point,
                radius: radius,
                color: Color(red: 0.16, green: 0.13, blue: 0.12).opacity((1 - p) * 0.42)
            )
        }

        // 外圈火環
        let ringRadius = 16 + 74 * eased
        strokeCircle(
            context: &context,
            center: center,
            radius: ringRadius,
            color: BBTheme.danger.opacity((1 - p) * 0.9),
            lineWidth: 2 + 5 * (1 - p)
        )
        strokeCircle(
            context: &context,
            center: center,
            radius: ringRadius * 0.68,
            color: BBTheme.gold.opacity((1 - p) * 0.85),
            lineWidth: 1.5 + 3 * (1 - p)
        )

        // 爆炸中心：白 → 黃 → 橘
        if p < 0.45 {
            let flash = p / 0.45
            let radius = 20 + 40 * (1 - pow(1 - flash, 2))
            fillCircle(context: &context, center: center, radius: radius, color: Color(red: 1.0, green: 0.55, blue: 0.15).opacity((1 - flash) * 0.85))
            fillCircle(context: &context, center: center, radius: radius * 0.62, color: BBTheme.gold.opacity((1 - flash) * 0.9))
            fillCircle(context: &context, center: center, radius: radius * 0.3, color: Color.white.opacity((1 - flash) * 0.85))
        }

        // 四射火花
        for index in 0..<20 {
            let seed = index + 307
            let angle = CGFloat(index) / 20 * 2 * .pi + unit(seed) * 0.6
            let speed = 50 + unit(seed + 43) * 75
            let gravity = 58 * p * p
            let point = CGPoint(
                x: center.x + cos(angle) * speed * eased,
                y: center.y + sin(angle) * speed * eased + gravity
            )
            let radius = max(0, (1 - p) * (2.2 + unit(seed + 91) * 4.6))
            guard radius > 0.25 else { continue }

            let color: Color
            switch index % 4 {
            case 0: color = BBTheme.danger
            case 1: color = Color(red: 1.0, green: 0.55, blue: 0.15)
            case 2: color = BBTheme.gold
            default: color = Color.white
            }
            fillCircle(context: &context, center: point, radius: radius, color: color.opacity(1 - p * 0.45))
        }
    }

    // MARK: Item — teal sparkle + bubbles

    private func drawItemSparkle(context: inout GraphicsContext, center: CGPoint, elapsed: TimeInterval, duration: TimeInterval) {
        guard elapsed < duration else { return }
        let p = CGFloat(elapsed / duration)
        let eased = 1 - pow(1 - p, 3)

        let ringRadius = 12 + 60 * eased
        strokeCircle(
            context: &context,
            center: center,
            radius: ringRadius,
            color: BBTheme.teal.opacity((1 - p) * 0.9),
            lineWidth: 1.5 + 4 * (1 - p)
        )

        // 向上升起的氣泡
        for index in 0..<10 {
            let seed = index + 401
            let angle = unit(seed) * 2 * .pi
            let distance = (10 + unit(seed + 19) * 42) * eased
            let rise = 55 * eased
            let point = CGPoint(
                x: center.x + cos(angle) * distance,
                y: center.y + sin(angle) * distance * 0.5 - rise
            )
            let radius = max(0, (1 - p) * (3 + unit(seed + 53) * 4))
            fillCircle(context: &context, center: point, radius: radius, color: BBTheme.teal.opacity((1 - p) * 0.75))
        }

        // 小星星閃光
        for index in 0..<10 {
            let seed = index + 503
            let angle = CGFloat(index) / 10 * 2 * .pi + unit(seed) * 0.5
            let distance = (22 + unit(seed + 23) * 48) * eased
            let point = CGPoint(
                x: center.x + cos(angle) * distance,
                y: center.y + sin(angle) * distance - 18 * p
            )
            let outer = max(0, (1 - p * 0.85) * (5.5 + unit(seed + 71) * 5))
            guard outer > 0.35 else { continue }

            let star = starPath(
                center: point,
                outerRadius: outer,
                innerRadius: outer * 0.4,
                points: 4,
                rotation: unit(seed + 11) * 2 * .pi + p * 3
            )
            let color = index % 2 == 0 ? BBTheme.teal : BBTheme.gold
            context.fill(star, with: .color(color.opacity(1 - p * 0.5)))
        }
    }

    // MARK: Drawing helpers

    private func fillCircle(context: inout GraphicsContext, center: CGPoint, radius: CGFloat, color: Color) {
        guard radius > 0.1 else { return }
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: rect), with: .color(color))
    }

    private func strokeCircle(context: inout GraphicsContext, center: CGPoint, radius: CGFloat, color: Color, lineWidth: CGFloat) {
        guard radius > 0.1, lineWidth > 0.1 else { return }
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.stroke(Path(ellipseIn: rect), with: .color(color), lineWidth: lineWidth)
    }

    private func starPath(center: CGPoint, outerRadius: CGFloat, innerRadius: CGFloat, points: Int, rotation: CGFloat) -> Path {
        var path = Path()
        let total = points * 2

        for index in 0..<total {
            let radius = index.isMultiple(of: 2) ? outerRadius : innerRadius
            let angle = rotation + CGFloat(index) * .pi / CGFloat(points) - .pi / 2
            let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }

    /// 可重現的偽隨機數（0..<1），讓同一顆粒在每一幀的位置保持連續。
    private func unit(_ seed: Int) -> CGFloat {
        let value = sin(Double(seed) * 12.9898 + 78.233) * 43758.5453
        return CGFloat(value - floor(value))
    }
}

#Preview("Holes") {
    let game = GameState()
    game._setHoleForTesting(index: 0, content: .bug)
    game._setHoleForTesting(index: 1, content: .goldenBug)
    game._setHoleForTesting(index: 2, content: .bomb)
    game._setHoleForTesting(index: 3, content: .item, item: .broom)
    return HoleView(hole: game.holes[0])
        .frame(width: 110, height: 110)
        .padding()
        .background(BBBackground())
        .environment(game)
        .preferredColorScheme(.dark)
}
