import XCTest

/// 맨 위에 둘 생각 고르기, 끊어둔 문장을 손대지 않고 넘어가기(한국어 고정).
final class TopAndNextUITests: QABase {

    private func card(_ text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS ','", text)).firstMatch
    }

    /// 오래된 생각을 길게 눌러 맨 위에 두면 방금 쓴 생각보다 위에 서고, 껐다 켜도 그대로다.
    func test01_PutThoughtOnTop() {
        launchToHome()
        let old = "먼저 쓴 생각 \(uid())", recent = "나중 쓴 생각 \(uid())"
        createThread([old])
        createThread([recent])
        XCTAssertTrue(card(old).waitForExistence(timeout: 5) && card(recent).exists)
        XCTAssertGreaterThan(card(old).frame.minY, card(recent).frame.minY, "고르기 전에는 나중에 쓴 생각이 위여야 한다")

        card(old).press(forDuration: 1.2)
        let put = app.buttons["맨 위에 두기"]
        XCTAssertTrue(put.waitForExistence(timeout: 3), "길게 누른 메뉴에 '맨 위에 두기'가 없다")
        put.tap(); sleep(1)
        snap("맨위에-둠")
        XCTAssertLessThan(card(old).frame.minY, card(recent).frame.minY, "고른 생각이 맨 위로 오지 않았다")

        relaunch()
        XCTAssertTrue(card(old).waitForExistence(timeout: 5))
        XCTAssertLessThan(card(old).frame.minY, card(recent).frame.minY, "다시 켠 뒤 고른 생각이 맨 위에 없다")

        card(old).press(forDuration: 1.2)
        let drop = app.buttons["맨 위에서 내리기"]
        XCTAssertTrue(drop.waitForExistence(timeout: 3), "올려 둔 생각의 메뉴에 '맨 위에서 내리기'가 없다")
        drop.tap(); sleep(1)
        XCTAssertGreaterThan(card(old).frame.minY, card(recent).frame.minY, "내린 뒤에도 맨 위에 남아 있다")
    }

    /// 끊어둔 문장이 채워진 채로 아무것도 쓰지 않아도 '다음'으로 넘어가고, 그 문장은 글로 올라가지 않는다.
    func test02_NextWithoutTouchingBridge() {
        launchToHome()
        let a = "끊어 둔 생각 \(uid())", bridge = "그렇다면 다음은 \(uid())"
        createThread([a])
        openThread(a)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH '끊어둔 문장'")).firstMatch.tap()
        let tv = app.textViews["끊어둔 문장"]
        XCTAssertTrue(tv.waitForExistence(timeout: 5))
        tv.typeText(bridge)
        app.buttons["저장"].tap(); sleep(1)

        app.buttons.matching(identifier: "이어서 생각하기").allElementsBoundByIndex.filter { $0.frame.minY > 600 }.first!.tap()
        let next = app.navigationBars.buttons["다음"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        snap("손대지-않음")
        XCTAssertTrue(next.isEnabled, "끊어둔 문장을 손대지 않으면 '다음'이 켜지지 않는다")
        XCTAssertTrue(app.buttons["생각 추가"].isEnabled, "끊어둔 문장을 그대로 올릴 수 없다")
        XCTAssertTrue(app.navigationBars.buttons["닫기"].exists, "손대지 않았는데 닫기가 사라졌다")
        next.tap(); sleep(1)
        snap("끊어두기-단계")
        app.navigationBars.buttons["완료"].tap(); sleep(1)

        XCTAssertTrue(app.staticTexts["1개 생각"].waitForExistence(timeout: 5), "손대지 않은 문장이 글로 올라갔다")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", bridge)).firstMatch.exists, "끊어둔 문장이 사라졌다")
    }
}
