import WidgetKit
import SwiftUI

// MARK: - 위젯 데이터 로더

struct WidgetDataLoader {
    static let appGroupID = "group.com.leeo.thinkflow"
    static let saveKey = "thought_threads_v1"

    static func loadThreads() -> [ThoughtThread] {
        let defaults = UserDefaults(suiteName: appGroupID)
        guard let data = defaults?.data(forKey: saveKey),
              let threads = try? JSONDecoder().decode([ThoughtThread].self, from: data) else {
            // 실데이터가 없으면 빈 상태를 그대로 보여준다 (샘플을 진짜처럼 띄우지 않음)
            return []
        }
        return threads
    }

    static func mostRecentThread() -> ThoughtThread? {
        loadThreads().sorted { $0.lastVisitedAt > $1.lastVisitedAt }.first
    }

    static func dormantThreads() -> [ThoughtThread] {
        loadThreads().filter { $0.daysSinceLastVisit >= 3 }
            .sorted { $0.daysSinceLastVisit > $1.daysSinceLastVisit }
    }
}

// MARK: - Timeline Entry

struct BridgeEntry: TimelineEntry {
    let date: Date
    let thread: ThoughtThread?
    let dormantThread: ThoughtThread?
    /// 이어생각 Pro 가 열려 있는가. 앱이 App Group 에 적어 둔 한 줄을 읽는다 (→ ProAccess).
    var isOpen: Bool = ProAccess.featuresOpen
}

// MARK: - Timeline Provider

struct BridgeTimelineProvider: AppIntentTimelineProvider {

    func placeholder(in context: Context) -> BridgeEntry {
        BridgeEntry(
            date: .now,
            thread: ThoughtThread.sampleThreads.first,
            dormantThread: nil
        )
    }

    func snapshot(for configuration: ConfigurationAppIntent, in context: Context) async -> BridgeEntry {
        let recent = WidgetDataLoader.mostRecentThread()
        let dormant = WidgetDataLoader.dormantThreads().first
        return BridgeEntry(date: .now, thread: recent, dormantThread: dormant)
    }

    func timeline(for configuration: ConfigurationAppIntent, in context: Context) async -> Timeline<BridgeEntry> {
        let recent = WidgetDataLoader.mostRecentThread()
        let dormant = WidgetDataLoader.dormantThreads().first
        let entry = BridgeEntry(date: .now, thread: recent, dormantThread: dormant)
        // 30분마다 갱신
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: .now)!
        return Timeline(entries: [entry], policy: .after(nextUpdate))
    }
}

// MARK: - 위젯 글자
// 위젯의 모든 글은 본문 크기 이상이다. 자리가 정해져 있어 글자 크기 설정을 따라 더 커지면 잘리므로
// 기본 크기에 묶어 두고, 다 들어가지 않는 정보는 줄이지 않고 뺀다. 주인공은 끊어둔 문장 하나다.

private extension View {
    func widgetText() -> some View { dynamicTypeSize(.large) }
}

/// 생각 이름 한 줄. 끝의 주황 심볼이 아래 글이 끊어둔 문장임을 알린다.
struct WidgetThreadHeader: View {
    let thread: ThoughtThread

    var body: some View {
        HStack(spacing: 5) {
            Text(verbatim: "\(thread.emoji) \(thread.displayTitle)")
                .font(.body.weight(.bold))
                .foregroundStyle(Color.subInk)
                .lineLimit(1)
            Spacer(minLength: 0)
            if !thread.bridge.nextQuestion.isEmpty {
                ThoughtSymbol(kind: .bridge, size: 15)
                    .accessibilityLabel(Text("다음에 생각할 것"))
            }
        }
    }
}

/// 생각이 하나도 없을 때.
struct WidgetEmptyView: View {
    var body: some View {
        VStack(spacing: 8) {
            ThoughtSymbol(kind: .bridge, size: 36)
                .accessibilityHidden(true)
            Text("새 생각을 시작하세요")
                .font(.body)
                .foregroundStyle(Color.subInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .widgetText()
    }
}

/// 위젯의 주인공: 끊어둔 문장. 없으면 지금까지의 핵심.
private struct WidgetMainLine: View {
    let thread: ThoughtThread
    var boxed = false

    var body: some View {
        if !thread.bridge.nextQuestion.isEmpty {
            let text = Text(thread.bridge.nextQuestion)
                .font(.body.weight(.medium))
                .foregroundStyle(Color.ink)
            if boxed {
                text
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.bridgeSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                text
            }
        } else if let core = thread.latestCore {
            Text(core.content)
                .font(.body)
                .foregroundStyle(Color.ink)
        }
    }
}

// MARK: - Small Widget (브릿지 미리보기)

/// 글자를 줄이지 않는다. 문장이 길면 생각 이름을 빼고 문장만 보이고, 그래도 길면 끝을 줄임표로 맺는다.
struct SmallWidgetView: View {
    let entry: BridgeEntry

    var body: some View {
        if let thread = entry.thread {
            ViewThatFits(in: .vertical) {
                VStack(alignment: .leading, spacing: 6) {
                    WidgetThreadHeader(thread: thread)
                    WidgetMainLine(thread: thread).fixedSize(horizontal: false, vertical: true)
                }
                WidgetMainLine(thread: thread).fixedSize(horizontal: false, vertical: true)
                WidgetMainLine(thread: thread)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .widgetText()
        } else {
            WidgetEmptyView()
        }
    }
}

// MARK: - Medium Widget (브릿지 전체 + 되살릴 생각)

/// 문장이 길면 되살릴 생각부터 빼고, 그다음 생각 이름을 뺀다.
struct MediumWidgetView: View {
    let entry: BridgeEntry

    var body: some View {
        if let thread = entry.thread {
            ViewThatFits(in: .vertical) {
                if let dormant = entry.dormantThread {
                    VStack(alignment: .leading, spacing: 6) {
                        WidgetThreadHeader(thread: thread)
                        WidgetMainLine(thread: thread, boxed: true).fixedSize(horizontal: false, vertical: true)
                        dormantLine(dormant)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    WidgetThreadHeader(thread: thread)
                    WidgetMainLine(thread: thread, boxed: true).fixedSize(horizontal: false, vertical: true)
                }
                WidgetMainLine(thread: thread).fixedSize(horizontal: false, vertical: true)
                WidgetMainLine(thread: thread)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .widgetText()
        } else {
            WidgetEmptyView()
        }
    }

    /// 되살릴 생각: 달 그림과 이름, 며칠째인지는 옅게
    private func dormantLine(_ dormant: ThoughtThread) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "moon.zzz.fill")
                .font(.body)
                .foregroundStyle(Color.subInk)
                .accessibilityLabel(Text("되살릴 생각"))
            Text(verbatim: "\(dormant.emoji) \(dormant.displayTitle)")
                .font(.body)
                .foregroundStyle(Color.ink)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text("\(dormant.daysSinceLastVisit)일째 잠자는 중")
                .font(.body)
                .foregroundStyle(Color.subInk)
                .lineLimit(1)
                .layoutPriority(1)
        }
    }
}

// MARK: - Adaptive Widget View

struct ThinkFlowWidgetEntryView: View {
    @Environment(\.widgetFamily) var widgetFamily
    var entry: BridgeEntry

    var body: some View {
        switch widgetFamily {
        case .systemMedium:
            MediumWidgetView(entry: entry)
        default:
            SmallWidgetView(entry: entry)
        }
    }
}

// MARK: - Widget Definition

struct ThinkFlowWidget: Widget {
    let kind: String = "widget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: ConfigurationAppIntent.self,
            provider: BridgeTimelineProvider()
        ) { entry in
            Group {
                if entry.isOpen {
                    ThinkFlowWidgetEntryView(entry: entry)
                } else {
                    LockedWidgetView()
                }
            }
            .containerBackground(Color.card, for: .widget)
            // 잠긴 위젯은 앱의 페이월로 — 무엇이 잠겼는지 그 자리에서 보여 준다.
            .widgetURL(entry.isOpen ? Self.deepLinkURL(for: entry.thread) : ProAccess.paywallURL)
        }
        .configurationDisplayName("이어생각")
        .description("멈춘 생각을 이어가세요. 헤밍웨이 브릿지를 홈 화면에서 확인합니다.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }

    // 탭하면 해당 스레드의 이어가기 시트가 바로 열리도록 스레드 id를 실어 보낸다
    static func deepLinkURL(for thread: ThoughtThread?) -> URL? {
        guard let thread else { return URL(string: "thinkflow://continue") }
        return URL(string: "thinkflow://continue?threadId=\(thread.id.uuidString)")
    }
}

// MARK: - 잠긴 위젯 (무료)

struct LockedWidgetView: View {
    var body: some View {
        // 자물쇠를 글머리에 넣어 긴 언어도 작은 위젯에 다 들어가게 한다
        (Text(Image(systemName: "lock.fill")) + Text(verbatim: " ") + Text("눌러서 이어생각 Pro로 위젯을 여세요"))
            .font(.body)
            .foregroundStyle(Color.subInk)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .dynamicTypeSize(.large)
    }
}

// MARK: - Preview

#Preview(as: .systemSmall) {
    ThinkFlowWidget()
} timeline: {
    BridgeEntry(date: .now, thread: ThoughtThread.sampleThreads.first, dormantThread: nil)
}

#Preview(as: .systemMedium) {
    ThinkFlowWidget()
} timeline: {
    BridgeEntry(
        date: .now,
        thread: ThoughtThread.sampleThreads.first,
        dormantThread: ThoughtThread.sampleThreads.last
    )
}
