import SwiftUI

/// 設定頁：音樂開關、音效開關、遊戲時長 30 / 60 / 90 秒。
struct SettingsView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings

        ZStack {
            BBBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    header

                    toggleCard(
                        icon: "music.note",
                        title: "背景音樂",
                        subtitle: "遊戲中循環播放節奏 BGM",
                        tint: BBTheme.teal,
                        isOn: $settings.musicOn
                    )

                    toggleCard(
                        icon: "speaker.wave.2.fill",
                        title: "音效",
                        subtitle: "命中、金色 Bug、炸彈與結束音效",
                        tint: BBTheme.lime,
                        isOn: $settings.sfxOn
                    )

                    durationCard
                    noteCard
                }
                .padding(.horizontal, 22)
                .padding(.top, 14)
                .padding(.bottom, 28)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
    }

    // MARK: - Sections

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("設定")
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .foregroundStyle(BBTheme.textPrimary)
                Text("打造你的殲滅節奏")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(BBTheme.textSecondary)
            }
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(BBTheme.textPrimary)
                    .frame(width: 38, height: 38)
                    .background(Color.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("關閉設定")
        }
        .padding(.bottom, 4)
    }

    private func toggleCard(
        icon: String,
        title: String,
        subtitle: String,
        tint: Color,
        isOn: Binding<Bool>
    ) -> some View {
        Toggle(isOn: isOn) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 42, height: 42)
                    .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(BBTheme.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(BBTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .tint(BBTheme.lime)
        .padding(16)
        .background(
            BBTheme.surface.opacity(0.9),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(tint.opacity(0.16), lineWidth: 1)
        )
    }

    private var durationCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "timer")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(BBTheme.gold)
                    .frame(width: 42, height: 42)
                    .background(
                        BBTheme.gold.opacity(0.14),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text("遊戲時長")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(BBTheme.textPrimary)
                    Text("目前設定：\(settings.duration) 秒")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(BBTheme.textSecondary)
                        .contentTransition(.numericText())
                }
                Spacer()
            }

            HStack(spacing: 10) {
                ForEach(SettingsStore.allowedDurations, id: \.self) { seconds in
                    durationOption(seconds)
                }
            }
        }
        .padding(16)
        .background(
            BBTheme.surface.opacity(0.9),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(BBTheme.gold.opacity(0.16), lineWidth: 1)
        )
        .animation(.snappy(duration: 0.25), value: settings.duration)
    }

    private func durationOption(_ seconds: Int) -> some View {
        let isSelected = settings.duration == seconds

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.72)) {
                settings.duration = seconds
            }
        } label: {
            VStack(spacing: 1) {
                Text("\(seconds)")
                    .font(.system(size: 23, weight: .heavy, design: .rounded))
                Text("秒")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .opacity(0.75)
            }
            .foregroundStyle(isSelected ? BBTheme.ink : BBTheme.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(isSelected ? BBTheme.lime : Color.white.opacity(0.06))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color.clear : Color.white.opacity(0.09),
                        lineWidth: 1
                    )
            }
            .scaleEffect(isSelected ? 1.03 : 1.0)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(seconds) 秒")
        .accessibilityValue(isSelected ? "已選取" : "未選取")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var noteCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(BBTheme.teal)
                .padding(.top, 1)
            Text("時長變更會在下一次開始遊戲時生效；音樂與音效開關則立即生效，暫停時背景音樂也會同步暫停。")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(BBTheme.textSecondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

// MARK: - Preview

#Preview("Settings") {
    SettingsView()
        .environment(PreviewFixtures.settings(suite: "preview.settings"))
}
