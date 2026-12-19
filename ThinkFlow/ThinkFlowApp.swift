import SwiftUI
import LeeoKit
import UserNotifications

@main
struct ThinkFlowApp: App {

    /// 금고(bootstrap 안)가 예약된 복원을 먼저 적용한 뒤에 읽도록 init 에서 꺼낸다.
    @State private var store: ThoughtStore
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // 백업 금고 · 사용량 기록 · 익명 사용 통계 · 크래시 진단 (FeedbackHub). 저장소보다 먼저 켠다.
        LeeoKit.bootstrap(ThinkFlowSpec.self)
        // 아래 수집기는 기기 안 보관용으로 그대로 둔다.
        CrashDiagnosticsCollector.shared.start()
        _store = State(initialValue: ThoughtStore.shared)
        // 끊어 둔 문장 알림을 누르면 그 생각을 연다 (→ ComebackReminder.swift).
        UNUserNotificationCenter.current().delegate = ComebackReminderDelegate.shared
    }

    private static let isUnitTestHost = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(store)
                .postTextSize()
                // 아이폰 듀오: 접힘을 재서 아래로 흘리고, 시트 · 알림창이 접힌 선을 비키게 한다.
                .foldAware()
                // App Store 이벤트 링크(<번들 ID>://paywall)로 열리면 요금제를 띄운다 (LeeoKit).
                .leeoPaywallLink { ProPaywallView(reason: .settings).environment(store) }
                .leeoSatisfactionCheck(ThinkFlowSpec.self)
                // 개발자가 보낸 의견에 답장하면, 앱이 앞으로 올 때 답장을 시트로 보여 준다 (LeeoKit).
                .leeoFeedbackReplyNotice(ThinkFlowSpec.self)
                // 유료가 되면 축하, 모든 사용자에게 한 번은 감사 인사 (LeeoKit)
                .leeoCelebrations(appName: ThinkFlowSpec.displayName)
                // 앱을 열 때 · 뒤로 보낼 때 Spotlight 색인을 새로 만든다 (Siri 가 생각을 찾는 곳).
                .onChange(of: scenePhase, initial: true) { _, phase in
                    guard phase != .inactive else { return }
                    Task { await ThoughtEntity.reindex() }
                    // Pro 영수증은 열 때마다 다시 읽는다 — 다른 기기에서 샀거나 환불 · 만료됐을 수 있다.
                    // 단위 시험이 앱을 띄울 때는 부르지 않는다 — 여기서 실제 샌드박스 상품을 먼저 받으면
                    // 시험의 스토어킷 세션보다 앞서 잡혀, 첫 해 할인이 없는 상품으로 시험이 가끔 실패했다.
                    if phase == .active, !Self.isUnitTestHost { Task { await ProStore.shared.refresh() } }
                    // 끊어 둔 문장 알림을 지금 글로 다시 쓴다.
                    if phase == .background { ComebackReminder.refresh() }
                }
                #if os(macOS)
                .frame(minWidth: 760, minHeight: 520)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 1100, height: 760)
        .commands { ThinkFlowCommands() }
        #endif

        #if os(macOS)
        // 이어생각 ▸ 설정…(⌘,). 아이폰은 톱니 단추가 같은 화면을 시트로 연다.
        Settings {
            ThinkFlowSupportView()
                .environment(store)
                .postTextSize()
                .frame(width: 520, height: 620)
        }
        #endif
    }
}
