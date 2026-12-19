import XCTest
@testable import ThinkFlow

/// 끊어 둔 문장 알림 — 오늘 그 시각이 지났으면 내일, 가장 최근에 끊어 둔 문장을 고른다.
final class ComebackReminderTests: XCTestCase {
    func testNextFireIsTodayOrTomorrow() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        let early = calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 7))!
        let late = calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 9))!
        XCTAssertEqual(ComebackReminder.nextFire(after: early, minutes: 8 * 60 + 30, calendar: calendar),
                       calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 8, minute: 30)))
        XCTAssertEqual(ComebackReminder.nextFire(after: late, minutes: 8 * 60 + 30, calendar: calendar),
                       calendar.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 8, minute: 30)))
    }

    func testPicksTheMostRecentlyCutSentence() {
        let now = Date()
        let older = ThoughtThread(title: "오래된", bridge: HemingwayBridge(nextQuestion: "그래서 왜", updatedAt: now.addingTimeInterval(-86_400 * 3)))
        let yesterday = ThoughtThread(title: "어제", bridge: HemingwayBridge(nextQuestion: "다음엔 이걸", updatedAt: now.addingTimeInterval(-86_400)))
        let blank = ThoughtThread(title: "빈", bridge: HemingwayBridge(nextQuestion: "  ", updatedAt: now))
        XCTAssertEqual(ComebackReminder.latestBridge([older, yesterday, blank])?.title, "어제")
        XCTAssertNil(ComebackReminder.latestBridge([blank]))
    }
}
