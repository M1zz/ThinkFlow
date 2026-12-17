import XCTest

/// QA 공용 도우미. 테스트마다 앱은 바깥 스크립트가 지우고 새로 깐다(격리).
class QABase: XCTestCase {
    var app: XCUIApplication!
    var lang = "ko"

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += lang == "ko"
            ? ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
            : ["-AppleLanguages", "(en-US)", "-AppleLocale", "en_US"]
    }

    override func tearDown() {
        if let run = testRun, run.failureCount > 0, app.state == .runningForeground {
            let s = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); s.name = "실패-\(name)"; s.lifetime = .keepAlways; add(s)
            let t = XCTAttachment(string: app.debugDescription); t.name = "계층-\(name)"; t.lifetime = .keepAlways; add(t)
        }
    }

    func snap(_ tag: String) {
        let s = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); s.name = tag; s.lifetime = .keepAlways; add(s)
    }

    /// 첫 실행 안내를 건너뛰고 첫 화면으로.
    func launchToHome() {
        app.launch()
        let skip = app.buttons[lang == "ko" ? "건너뛰기" : "Skip"]
        if skip.waitForExistence(timeout: 4) { skip.tap() }
        dismissTip()
    }

    func dismissTip() {
        let close = app.buttons.matching(identifier: "xmark").firstMatch
        if close.waitForExistence(timeout: 1.5), close.isHittable { close.tap() }
    }

    func relaunch() {
        app.terminate()
        app.launch()
        dismissTip()
    }

    /// 생각 꺼내기로 줄들을 적고, 첫 줄을 생각 스레드로 시작한다.
    func createThread(_ lines: [String], start: String? = nil) {
        let entry = app.buttons[lang == "ko" ? "생각 꺼내기" : "Brain dump"].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 5), "생각 꺼내기 입력 칸이 없다")
        entry.tap()
        let tv = app.textViews.firstMatch
        XCTAssertTrue(tv.waitForExistence(timeout: 5))
        tv.typeText(lines.joined(separator: "\n"))
        app.navigationBars.buttons.element(boundBy: 1).tap() // 다 꺼냈어요
        let pick = app.buttons[start ?? lines[0]].firstMatch
        if pick.waitForExistence(timeout: 3) {
            pick.tap()
            let go = app.buttons.allElementsBoundByIndex.filter { $0.exists && $0.frame.minY > 300 && $0.isHittable && $0.frame.width > 300 && $0.label != (start ?? lines[0]) && !lines.contains($0.label) }.first
            XCTAssertNotNil(go, "이걸로 시작하기 버튼이 없다"); go?.tap()
        }
        sleep(1)
    }

    /// 첫 화면에서 그 글을 담은 생각 카드를 연다.
    func openThread(_ text: String) {
        let card = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS ','", text)).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5), "첫 화면에 '\(text)' 생각 카드가 없다")
        card.tap()
        XCTAssertTrue(app.navigationBars.buttons["BackButton"].waitForExistence(timeout: 5) || app.buttons["BackButton"].waitForExistence(timeout: 1))
    }

    func uid() -> String { String(Int(Date().timeIntervalSince1970) % 100000) }
}
