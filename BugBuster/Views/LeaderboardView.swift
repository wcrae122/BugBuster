import SwiftUI

/// 排行榜：以 List 顯示持久化的前 10 名成績。
struct LeaderboardView: View {
    @Environment(ScoreStore.self) private var scores
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            BBBackground()

            VStack(spacing: 12) {
                header
                summaryCard

                if scores.records.isEmpty {
                    emptyState
                } else {
                    recordsList
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 14)
            .padding(.bottom, 8)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
    }

    // MARK: - Sections

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("排行榜")
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .foregroundStyle(BBTheme.textPrimary)
                Text("前 10 名戰績，持續更新")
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
            .accessibilityLabel("關閉排行榜")
        }
    }

    private var summaryCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(BBTheme.gold.opacity(0.15))
                    .frame(width: 58, height: 58)
                Image(systemName: "crown.fill")
                    .font(.system(size: 23, weight: .bold))
                    .foregroundStyle(BBTheme.gold)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("歷史最高分")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(BBTheme.textSecondary)
                    .tracking(1)
                Text(scores.best == 0 ? "還沒有紀錄" : "\(scores.best) 分")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundStyle(scores.best == 0 ? BBTheme.textSecondary : BBTheme.gold)
                    .contentTransition(.numericText())
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("已記錄")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(BBTheme.textSecondary)
                Text("\(scores.records.count) / \(ScoreStore.maxRecords)")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(BBTheme.textPrimary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            LinearGradient(
                colors: [BBTheme.surfaceLight, BBTheme.surface],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 26, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(BBTheme.gold.opacity(0.2), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 20)
            ZStack {
                Circle()
                    .fill(BBTheme.lime.opacity(0.1))
                    .frame(width: 120, height: 120)
                Text("🏆")
                    .font(.system(size: 56))
            }
            Text("排行榜還是空的")
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(BBTheme.textPrimary)
            Text("完成第一局遊戲，你的成績就會出現在這裡。\n努力擠進前 10 名吧！")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(BBTheme.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
            Spacer(minLength: 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 20)
    }

    private var recordsList: some View {
        List {
            ForEach(Array(scores.records.enumerated()), id: \.element.id) { index, record in
                LeaderboardRow(rank: index + 1, record: record)
                    .listRowInsets(EdgeInsets(top: 5, leading: 0, bottom: 5, trailing: 0))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 1)
        .accessibilityLabel("成績列表")
    }
}

private struct LeaderboardRow: View {
    let rank: Int
    let record: ScoreRecord

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(rankTint.opacity(rank <= 3 ? 0.2 : 0.1))
                    .frame(width: 42, height: 42)
                if rank <= 3 {
                    Text(medal)
                        .font(.system(size: 21))
                } else {
                    Text("\(rank)")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(BBTheme.textSecondary)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("\(record.score) 分")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(rank == 1 ? BBTheme.gold : BBTheme.textPrimary)
                Text(record.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(BBTheme.textSecondary)
            }

            Spacer()

            if rank == 1 {
                Image(systemName: "crown.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(BBTheme.gold)
            } else {
                Text("TOP \(rank)")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(BBTheme.textSecondary.opacity(0.8))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            rowBackground,
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(rankTint.opacity(rank <= 3 ? 0.26 : 0.08), lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("第 \(rank) 名，\(record.score) 分，\(record.date.formatted(date: .abbreviated, time: .shortened))")
    }

    private var medal: String {
        switch rank {
        case 1: return "🥇"
        case 2: return "🥈"
        default: return "🥉"
        }
    }

    private var rankTint: Color {
        switch rank {
        case 1: return BBTheme.gold
        case 2: return Color(red: 0.78, green: 0.88, blue: 0.92)
        case 3: return Color(red: 0.92, green: 0.63, blue: 0.42)
        default: return BBTheme.teal
        }
    }

    private var rowBackground: AnyShapeStyle {
        if rank == 1 {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [BBTheme.gold.opacity(0.18), BBTheme.surface.opacity(0.92)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
        }
        return AnyShapeStyle(BBTheme.surface.opacity(0.88))
    }
}

// MARK: - Preview

#Preview("Leaderboard") {
    LeaderboardView()
        .environment(PreviewFixtures.scores(suite: "preview.leaderboard", values: [120, 360, 80, 240, 460, 60, 180]))
}
