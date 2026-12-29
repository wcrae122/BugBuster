import SwiftUI

/// 教學頁：TabView 的 3 頁分頁，第一次開啟 App 時由 HomeView 自動彈出。
struct TutorialView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.dismiss) private var dismiss

    @State private var page = 0

    private let pages: [TutorialPage] = [
        TutorialPage(
            emoji: "🐛",
            title: "敲下去，別讓牠溜走",
            subtitle: "一般 Bug 每隻 +10 分，出現機率 70%。\n沒在時間內敲到而過期，連擊就會歸零；5×5 版面中會隨機解鎖新洞口（最多 25 個）。",
            chips: ["🐛 Bug +10 分", "洞口最多 25 個"],
            tint: BBTheme.lime
        ),
        TutorialPage(
            emoji: "🌟",
            title: "金色驚喜、炸彈與道具",
            subtitle: "🌟 金色 Bug 基本分 +50，機率 10%，停留時間更短。\n💣 炸彈別碰！點到 −30 分並歸零連擊；炸彈自己消失不算漏掉。\n打倒蟲蟲有機率掉落 🧹 除蟲掃帚，點擊可隨機清除 1 個新增洞口。",
            chips: ["🌟 +50・10%", "🧹 清除 1 個新洞口"],
            tint: BBTheme.gold
        ),
        TutorialPage(
            emoji: "🔥",
            title: "連擊越多，倍率越高",
            subtitle: "點對就 +1 連擊，每 3 連擊 +1 倍（×2、×3、×4…），沒有上限！\n按暫停時倒數與洞口時間都會凍結；時長可在設定選 30 / 60 / 90 秒。",
            chips: ["3 連擊 ×2", "無上限倍率"],
            tint: BBTheme.teal
        )
    ]

    var body: some View {
        ZStack {
            BBBackground()

            VStack(spacing: 10) {
                header

                TabView(selection: $page) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                        tutorialPage(item, isCurrent: page == index)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.25), value: page)

                pageDots

                Button {
                    advance()
                } label: {
                    if page == pages.count - 1 {
                        Label("開始殲滅", systemImage: "play.fill")
                    } else {
                        Label("下一頁", systemImage: "arrow.right")
                    }
                }
                .buttonStyle(BBPrimaryButtonStyle())

                if page < pages.count - 1 {
                    Button("跳過教學") {
                        finish()
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(BBTheme.textSecondary)
                    .frame(height: 20)
                } else {
                    Text(" ")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .frame(height: 20)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 14)
            .padding(.bottom, 12)
            .frame(maxWidth: 560)
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
        .onDisappear {
            // 不论是按完成、跳過或下滑關閉，都視為看過教學。
            settings.hasSeenTutorial = true
        }
    }

    // MARK: - Sections

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("怎麼玩")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundStyle(BBTheme.textPrimary)
                Text("3 個步驟，成為 Bug 終結者")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(BBTheme.textSecondary)
            }
            Spacer()
            Button {
                finish()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(BBTheme.textPrimary)
                    .frame(width: 38, height: 38)
                    .background(Color.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("關閉教學")
        }
    }

    private func tutorialPage(_ item: TutorialPage, isCurrent: Bool) -> some View {
        VStack(spacing: 16) {
            Spacer(minLength: 0)

            ZStack {
                Circle()
                    .fill(item.tint.opacity(0.13))
                    .frame(width: 186, height: 186)
                Circle()
                    .strokeBorder(
                        item.tint.opacity(0.32),
                        style: StrokeStyle(lineWidth: 2, dash: [5, 8])
                    )
                    .frame(width: 212, height: 212)
                    .rotationEffect(.degrees(isCurrent ? 18 : -18))
                    .animation(.easeInOut(duration: 0.45), value: isCurrent)
                Text(item.emoji)
                    .font(.system(size: 88))
                    .shadow(color: item.tint.opacity(0.5), radius: 18)
                    .scaleEffect(isCurrent ? 1 : 0.86)
                    .animation(.spring(response: 0.45, dampingFraction: 0.68), value: isCurrent)
            }
            .frame(height: 222)

            Text(item.title)
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundStyle(BBTheme.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)

            Text(item.subtitle)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(BBTheme.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                ForEach(item.chips, id: \.self) { chip in
                    Text(chip)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(item.tint)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(item.tint.opacity(0.11), in: Capsule())
                        .overlay(Capsule().strokeBorder(item.tint.opacity(0.22), lineWidth: 1))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
    }

    private var pageDots: some View {
        HStack(spacing: 7) {
            ForEach(pages.indices, id: \.self) { index in
                Capsule()
                    .fill(index == page ? BBTheme.lime : Color.white.opacity(0.2))
                    .frame(width: index == page ? 26 : 8, height: 8)
                    .animation(.spring(response: 0.3, dampingFraction: 0.72), value: page)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("第 \(page + 1) 頁，共 \(pages.count) 頁")
    }

    // MARK: - Actions

    private func advance() {
        if page < pages.count - 1 {
            withAnimation(.easeInOut(duration: 0.25)) {
                page += 1
            }
        } else {
            finish()
        }
    }

    private func finish() {
        settings.hasSeenTutorial = true
        dismiss()
    }
}

private struct TutorialPage {
    let emoji: String
    let title: String
    let subtitle: String
    let chips: [String]
    let tint: Color
}

// MARK: - Preview

#Preview("Tutorial") {
    TutorialView()
        .environment(PreviewFixtures.settings(suite: "preview.tutorial"))
}
