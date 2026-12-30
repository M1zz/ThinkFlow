import ActivityKit
import WidgetKit
import SwiftUI

// 속성 정의는 앱 타겟과 공유하는 ThinkFlow/Models/ThinkingSessionAttributes.swift 에 있다.

// MARK: - Live Activity Widget

struct ThinkingSessionLiveActivity: Widget {
    /// 잠금 화면 배너와 다이내믹 아일랜드는 언제나 검은 바탕이다. 밝은 모드에서도 어두운 바탕용 주황(#FF8A45)을 쓴다.
    private static let orange = Color(red: 1, green: 0x8A / 255, blue: 0x45 / 255)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ThinkingSessionAttributes.self) { context in
            // 잠금 화면 / 배너 UI
            lockScreenView(context: context)
                .activityBackgroundTint(.black.opacity(0.8))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 4) {
                        Text(context.attributes.threadEmoji)
                            .font(.title3)
                        Text(context.attributes.threadTitle)
                            .font(.body)
                            .fontWeight(.bold)
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Label {
                        Text(context.attributes.sessionStartDate, style: .timer)
                            .font(.body)
                            .fontWeight(.semibold)
                            .monospacedDigit()
                    } icon: {
                        Image(systemName: "arrow.turn.down.right")
                    }
                    .foregroundStyle(Self.orange)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if !context.state.nextQuestion.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("지금 생각할 것", systemImage: "arrow.turn.down.right")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Self.orange)
                            Text(context.state.nextQuestion)
                                .font(.body)
                                .fontWeight(.medium)
                                .lineLimit(2)
                        }
                        .padding(.horizontal, 4)
                    }
                }
            } compactLeading: {
                HStack(spacing: 3) {
                    Text(context.attributes.threadEmoji)
                    Image(systemName: "arrow.turn.down.right")
                        .foregroundStyle(Self.orange)
                }
            } compactTrailing: {
                Text(context.attributes.sessionStartDate, style: .timer)
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .foregroundStyle(Self.orange)
            } minimal: {
                Image(systemName: "arrow.turn.down.right")
                    .foregroundStyle(Self.orange)
            }
            .widgetURL(URL(string: "thinkflow://continue?threadId=\(context.attributes.threadID.uuidString)"))
            .keylineTint(Self.orange)
        }
    }

    // MARK: - 잠금 화면 뷰

    @ViewBuilder
    private func lockScreenView(context: ActivityViewContext<ThinkingSessionAttributes>) -> some View {
        // 잠금 화면 배너는 160pt 까지다. 본문 크기 네 줄이 그 안에 들어가게 간격을 잡는다
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Text(context.attributes.threadEmoji)
                        .font(.title3)
                    Text(context.attributes.threadTitle)
                        .font(.body)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }

                Spacer()

                // 타이머
                HStack(spacing: 4) {
                    Image(systemName: "arrow.turn.down.right")
                        .font(.body)
                        .foregroundStyle(Self.orange)
                    Text(context.attributes.sessionStartDate, style: .timer)
                        .font(.body)
                        .fontWeight(.semibold)
                        .monospacedDigit()
                        .foregroundStyle(Self.orange)
                }
            }

            if !context.state.nextQuestion.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Label("지금 생각할 것", systemImage: "arrow.turn.down.right")
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(Self.orange)
                        .lineLimit(1)
                    Text(context.state.nextQuestion)
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(2)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Self.orange.opacity(0.18))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(14)
        .dynamicTypeSize(.large)
    }
}

// MARK: - Preview

extension ThinkingSessionAttributes {
    fileprivate static var preview: ThinkingSessionAttributes {
        ThinkingSessionAttributes(
            threadID: UUID(),
            threadTitle: "숏폼 vs 딥워크",
            threadEmoji: "🧠",
            sessionStartDate: Date()
        )
    }
}

extension ThinkingSessionAttributes.ContentState {
    fileprivate static var thinking: ThinkingSessionAttributes.ContentState {
        ThinkingSessionAttributes.ContentState(
            nextQuestion: "의도적 지루함을 설계하면 깊은 사고가 회복될까?"
        )
    }
}

#Preview("Notification", as: .content, using: ThinkingSessionAttributes.preview) {
    ThinkingSessionLiveActivity()
} contentStates: {
    ThinkingSessionAttributes.ContentState.thinking
}
