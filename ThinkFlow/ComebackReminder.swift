import SwiftUI
import UserNotifications

/// 정한 시간에 어제 끊어 둔 문장으로 다시 부르는 알림 — 기기 안에서만 예약한다(서버 없음). 무료 기능이라 요금제 게이트가 없다.
/// 본문은 예약할 때 가장 최근에 끊어 둔 문장(다음 질문)으로 만들고, 앱이 뒤로 갈 때 · 설정이 바뀔 때 다시 예약한다.
/// 끊어 둔 문장이 없으면 보내지 않는다. 누르면 그 생각을 연다.
enum ComebackReminder {
    static let onKey = "comeback.on"
    /// 자정부터 센 분.
    static let timeKey = "comeback.minutes"
    static let defaultMinutes = 8 * 60 + 30
    private static let id = "comeback.daily"

    /// 다음에 울릴 시각.
    static func nextFire(after now: Date, minutes: Int, calendar: Calendar = .current) -> Date? {
        calendar.nextDate(after: now, matching: DateComponents(hour: minutes / 60, minute: minutes % 60),
                          matchingPolicy: .nextTime)
    }

    /// 가장 최근에 끊어 둔 문장이 있는 생각.
    static func latestBridge(_ threads: [ThoughtThread]) -> ThoughtThread? {
        threads
            .filter { !$0.bridge.nextQuestion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .max { $0.bridge.updatedAt < $1.bridge.updatedAt }
    }

    /// 켜져 있으면 지금 끊어 둔 문장으로 다시 예약하고, 꺼져 있으면 지운다.
    @MainActor static func refresh() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: onKey), let thread = latestBridge(ThoughtStore.shared.threads) else { return }
        let minutes = defaults.object(forKey: timeKey) as? Int ?? defaultMinutes

        let content = UNMutableNotificationContent()
        content.title = thread.displayTitle
        content.body = thread.bridge.nextQuestion.trimmingCharacters(in: .whitespacesAndNewlines) + "…"
        content.sound = .default
        content.userInfo = ["thread": thread.id.uuidString]
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: DateComponents(hour: minutes / 60, minute: minutes % 60), repeats: true)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}

/// 알림을 누르면 그 생각을 연다. 앱이 앞에 있어도 배너를 보인다.
final class ComebackReminderDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = ComebackReminderDelegate()

    /// `@MainActor` 가 없으면 끝났다는 답이 메인 밖에서 나가 UIKit 이 앱을 멈춘다(알림을 누르면 꺼짐).
    @MainActor
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let raw = response.notification.request.content.userInfo["thread"] as? String,
              let id = UUID(uuidString: raw) else { return }
        await MainActor.run { ThoughtStore.shared.openRequestID = id }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

/// 설정의 스위치 하나 + 시각. 처음 켤 때 권한을 묻고, 막혀 있으면 설정 앱으로 가는 한 줄을 보인다.
struct ComebackReminderRows: View {
    let title: LocalizedStringKey
    @AppStorage(ComebackReminder.onKey) private var on = false
    @AppStorage(ComebackReminder.timeKey) private var minutes = ComebackReminder.defaultMinutes
    @State private var denied = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        Toggle(title, isOn: $on)
            .onChange(of: on) { _, isOn in
                guard isOn else { return ComebackReminder.refresh() }
                Task {
                    let granted = (try? await UNUserNotificationCenter.current()
                        .requestAuthorization(options: [.alert, .sound])) ?? false
                    denied = !granted
                    if !granted { on = false }
                    ComebackReminder.refresh()
                }
            }
            .task {
                let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
                denied = on && status == .denied
            }
        if on {
            DatePicker("시간", selection: time, displayedComponents: .hourAndMinute)
        }
        if denied {
            Button("알림이 꺼져 있어요. 설정에서 켜 주세요.") {
                #if os(macOS)
                let settings = "x-apple.systempreferences:com.apple.Notifications-Settings.extension"
                #else
                let settings = UIApplication.openSettingsURLString
                #endif
                if let url = URL(string: settings) { openURL(url) }
            }
            .font(.body)
        }
    }

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            ComebackReminder.refresh()
        }
    }
}
