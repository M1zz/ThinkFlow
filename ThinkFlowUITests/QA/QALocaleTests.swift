import XCTest

/// 다국어: 언어마다 주요 화면을 돌며 번역 안 된 글 · 키 노출 · 죽음을 잡는다.
/// 문구가 아니라 자리 · 종류 · 식별자로 찾는다.
class QALocaleBase: QABase {
    var problems: [String] = []

    func hasHangul(_ s: String) -> Bool { s.unicodeScalars.contains { (0xAC00...0xD7A3).contains($0.value) || (0x3131...0x318E).contains($0.value) } }
    func looksLikeKey(_ s: String) -> Bool { s.range(of: "^[a-z][a-zA-Z0-9_]*(\\.[a-zA-Z0-9_]+)+$", options: .regularExpression) != nil }

    /// 화면의 글을 모아 검사하고 스크린샷을 남긴다.
    func check(_ screen: String) {
        XCTAssertEqual(app.state, .runningForeground, "[\(lang)] \(screen) 에서 앱이 꺼졌다")
        let s = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); s.name = "\(lang)-\(screen)"; s.lifetime = .keepAlways; add(s)
        let els = app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@", [XCUIElement.ElementType.staticText.rawValue, XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.link.rawValue, XCUIElement.ElementType.textView.rawValue].map { NSNumber(value: $0) }))
        var labels: [String] = []
        for e in els.allElementsBoundByIndex where e.exists {
            let f = e.frame
            guard f.minY < 940, f.height > 0, f.width > 0 else { continue }
            if e.frame.minY > 580 && (e.identifier == "shift" || e.label.count <= 1) { continue } // 키보드 글자
            labels.append(e.label)
            if let v = e.placeholderValue, !v.isEmpty { labels.append(v) }
        }
        print("LABELS [\(lang)] \(screen): \(labels.filter{ !$0.isEmpty }.joined(separator: " | "))")
        for l in Set(labels) where !l.isEmpty {
            if lang != "ko" && hasHangul(l) && !l.contains(userText) { problems.append("[\(lang)] \(screen): 한글이 보임 — \(l)") }
            if looksLikeKey(l) { problems.append("[\(lang)] \(screen): 번역 키가 그대로 보임 — \(l)") }
        }
    }
    var userText = "QA"

    func tapSkipIfOnboarding() -> Bool {
        sleep(3)
        let skip = app.buttons.allElementsBoundByIndex.first { $0.exists && $0.isHittable && $0.frame.minX < 130 && $0.frame.minY > 55 && $0.frame.minY < 120 }
        if let skip { skip.tap(); sleep(1); return true }
        return false
    }

    func walk() {
        app.launch()
        check("01-첫실행안내")
        _ = tapSkipIfOnboarding()
        dismissTip()
        check("02-첫화면-빈")
        let entry = app.buttons.allElementsBoundByIndex.first { $0.exists && $0.frame.minY >= 105 && $0.frame.minY < 125 && $0.frame.width > 400 }
        XCTAssertNotNil(entry, "[\(lang)] 첫 화면 입력 칸을 못 찾음"); entry!.tap()
        let tv = app.textViews.firstMatch; XCTAssertTrue(tv.waitForExistence(timeout: 5))
        check("03-생각꺼내기")
        let a = "QA one \(uid())", b = "QA two \(uid())"
        tv.typeText("\(a)\n\(b)")
        app.navigationBars.buttons.element(boundBy: 1).tap(); sleep(1)
        check("04-어떤것부터")
        app.buttons[a].tap(); sleep(1)
        let go = app.buttons.allElementsBoundByIndex.first { $0.exists && $0.isHittable && $0.frame.width > 300 && $0.frame.minY > 300 && $0.label != a && $0.label != b }
        XCTAssertNotNil(go); go!.tap(); sleep(1)
        check("05-첫화면-생각있음")
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS ','", a)).firstMatch.tap(); sleep(1)
        check("06-생각상세")
        app.buttons.allElementsBoundByIndex.first { $0.exists && $0.frame.minY > 600 && $0.frame.width > 300 }!.tap(); sleep(1)
        check("07-이어쓰기")
        app.navigationBars.buttons.element(boundBy: 0).tap(); sleep(1)
        app.buttons.matching(identifier: "BackButton").firstMatch.tap(); sleep(1)
        app.buttons["gearshape"].tap(); sleep(1)
        check("08-설정")
        app.swipeUp(); sleep(1)
        check("09-설정-아래")
        app.swipeDown(); app.swipeDown(); sleep(1)
        let pro = app.buttons.allElementsBoundByIndex.first { $0.exists && $0.isHittable && $0.frame.minY > 140 && $0.frame.minY < 200 && $0.frame.height > 80 }
        if let pro { pro.tap(); sleep(2); check("10-Pro안내") }
        XCTAssertTrue(problems.isEmpty, problems.joined(separator: "\n"))
    }
}

final class QALocaleKoTests: QALocaleBase {
    override func setUp() { lang = "ko"; super.setUp() }
    func testKoreanScreens() { walk() }
}

final class QALocaleEnTests: QALocaleBase {
    override func setUp() { lang = "en"; super.setUp() }
    func testEnglishScreens() { walk() }
}
