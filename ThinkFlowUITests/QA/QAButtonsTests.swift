import XCTest

/// 설정이 남는지, 주요 화면의 버튼이 반응하고 돌아올 길이 있는지 본다(한국어 고정).
/// 결제 · 바깥 링크 · 리뷰는 누르지 않는다.
final class QAButtonsTests: QABase {

    func openSettings() {
        app.buttons["gearshape"].tap()
        XCTAssertTrue(app.navigationBars["설정"].waitForExistence(timeout: 5), "설정이 열리지 않는다")
    }

    func closeSettings() {
        app.navigationBars["설정"].swipeDown(velocity: .fast)
        sleep(1)
        if app.navigationBars["설정"].exists { app.swipeDown(velocity: .fast); sleep(1) }
    }

    /// 글자 크기를 바꾸면 다시 켜도 남는다.
    func test01_FontSizeSettingPersists() {
        launchToHome()
        openSettings()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '글자 크기'")).firstMatch
        XCTAssertTrue(row.exists); let before = row.label
        row.tap(); sleep(1)
        snap("글자크기-메뉴")
        print("=== DUMP font ===\n\(app.debugDescription)\n=== END ===")
        let opts = app.buttons.allElementsBoundByIndex.filter { $0.exists && $0.isHittable && !$0.label.isEmpty && !before.hasSuffix($0.label) && !$0.label.hasPrefix("글자 크기") && $0.frame.minY > 150 && $0.frame.minY < 700 && $0.frame.width < 360 }
        XCTAssertFalse(opts.isEmpty, "글자 크기 선택지가 없다")
        let pick = opts[min(1, opts.count - 1)]; let pickedLabel = pick.label
        pick.tap(); sleep(1)
        let after = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '글자 크기'")).firstMatch.label
        XCTAssertNotEqual(after, before, "글자 크기를 골랐는데 바뀌지 않았다 (\(pickedLabel))")
        relaunch()
        openSettings()
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label BEGINSWITH '글자 크기'")).firstMatch.label, after, "다시 켠 뒤 글자 크기가 되돌아갔다")
    }

    /// 설정 화면: 안쪽 화면으로 들어갔다 돌아오고, 시트로 닫힌다.
    func test02_SettingsRowsRespondAndReturn() {
        launchToHome()
        openSettings()
        var dead: [String] = []
        for label in ["앞으로 만들 기능", "Siri와 단축어", "피드백 보내기"] {
            let b = app.buttons[label].firstMatch
            if !b.isHittable { app.swipeUp(); sleep(1) }
            guard b.exists else { dead.append("\(label): 없음"); continue }
            b.tap(); sleep(2)
            snap("설정-\(label)")
            XCTAssertEqual(app.state, .runningForeground, "\(label) 을 누르자 앱이 꺼졌다/나갔다")
            if app.navigationBars["설정"].exists && app.navigationBars["설정"].frame.minY < 140 && app.buttons[label].isHittable {
                dead.append("\(label): 눌러도 반응 없음")
            }
            let back = app.navigationBars.buttons["BackButton"].exists ? app.navigationBars.buttons["BackButton"] : app.buttons["BackButton"].firstMatch
            if back.exists { back.tap() } else {
                let cancel = ["닫기", "취소", "완료"].map { app.buttons[$0] }.first { $0.exists && $0.isHittable }
                if let cancel { cancel.tap() } else { app.swipeDown(velocity: .fast) }
            }
            sleep(1)
            if !app.buttons[label].exists { app.swipeDown(); sleep(1) }
            if !app.navigationBars["설정"].exists { dead.append("\(label): 돌아올 길 없음") ; openSettings() }
        }
        // 친구에게 소개하기: 공유 창이 뜨는지만 보고 닫는다
        let share = app.buttons["친구에게 소개하기"]
        if share.exists { share.tap(); sleep(2); snap("설정-친구에게")
            let sheet = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            let shareUp = app.otherElements["ActivityListView"].exists || app.navigationBars["UIActivityContentView"].exists || app.buttons["닫기"].exists || app.cells.count > 0
            if !shareUp { dead.append("친구에게 소개하기: 공유 창이 안 뜸") }
            if app.buttons["닫기"].exists { app.buttons["닫기"].tap() } else { app.swipeDown(velocity: .fast) }
            _ = sheet; sleep(1)
        }
        // 개발자 응원하기: 들어가서 보기만 (구매 버튼은 누르지 않음)
        let tip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '개발자 응원하기'")).firstMatch
        if tip.exists { tip.tap(); sleep(2); snap("설정-응원하기")
            print("=== DUMP tip ===\n\(app.debugDescription)\n=== END ===")
            if app.navigationBars.buttons["BackButton"].exists { app.navigationBars.buttons["BackButton"].tap() } else if app.buttons["닫기"].exists { app.buttons["닫기"].tap() } else { app.swipeDown(velocity: .fast) }
            sleep(1)
        }
        closeSettings()
        XCTAssertTrue(app.buttons["생각 꺼내기"].firstMatch.waitForExistence(timeout: 3) && app.buttons["생각 꺼내기"].firstMatch.isHittable, "설정을 닫고 첫 화면으로 돌아오지 못했다")
        XCTAssertTrue(dead.isEmpty, dead.joined(separator: "\n"))
    }

    /// 생각 상세: 복사 · 공유 · 정렬 · 생각 수정 취소가 반응하고 화면이 막히지 않는다.
    func test03_ThreadButtonsRespond() {
        launchToHome()
        let a = "버튼 생각 \(uid())"
        createThread([a])
        openThread(a)
        var dead: [String] = []
        // 공유
        app.navigationBars.buttons["paperplane"].tap(); sleep(2); snap("상세-공유")
        print("=== DUMP share ===\n\(app.debugDescription)\n=== END ===")
        if app.navigationBars.buttons["BackButton"].isHittable { dead.append("공유: 눌러도 반응 없음") }
        else { if app.buttons["닫기"].exists { app.buttons["닫기"].tap() } else { app.swipeDown(velocity: .fast) }; sleep(1) }
        XCTAssertTrue(app.navigationBars.buttons["BackButton"].waitForExistence(timeout: 3) && app.navigationBars.buttons["BackButton"].isHittable, "공유 창을 닫고 상세로 돌아오지 못했다")
        // 정렬
        app.buttons["더 보기"].tap(); sleep(1)
        let sort = app.buttons["오래된순"]; XCTAssertTrue(sort.waitForExistence(timeout: 3)); sort.tap(); sleep(1)
        app.buttons["더 보기"].tap(); sleep(1)
        snap("상세-정렬후")
        if app.buttons["오래된순"].exists && !app.buttons["최신순"].exists { dead.append("정렬: 오래된순을 눌렀는데 메뉴가 그대로") }
        // 열린 메뉴는 빈 곳을 눌러 닫는다
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).tap(); sleep(1)
        // 복사(생각 하나)
        app.buttons["복사"].firstMatch.tap(); sleep(1); snap("상세-복사")
        XCTAssertEqual(app.state, .runningForeground)
        // 수정 열고 취소
        app.buttons["수정"].firstMatch.tap(); sleep(1)
        let cancel = ["취소", "닫기"].map { app.buttons[$0] }.first { $0.exists && $0.isHittable }
        if let cancel { cancel.tap() } else { dead.append("수정: 취소/닫기 버튼이 없음"); app.swipeDown(velocity: .fast) }
        sleep(1)
        XCTAssertTrue(app.staticTexts[a].exists, "수정을 취소했는데 글이 바뀌었다")
        // 이어쓰기 열고 닫기
        app.buttons.matching(identifier: "이어서 생각하기").allElementsBoundByIndex.filter { $0.frame.minY > 600 }.first!.tap(); sleep(1)
        app.navigationBars.buttons["닫기"].tap(); sleep(1)
        XCTAssertTrue(app.navigationBars.buttons["BackButton"].isHittable, "이어쓰기를 닫고 상세로 돌아오지 못했다")
        app.navigationBars.buttons["BackButton"].tap(); sleep(1)
        // 첫 화면 카드의 공유
        let cardShare = app.buttons.matching(identifier: "paperplane").firstMatch
        cardShare.tap(); sleep(2); snap("첫화면-카드공유")
        if app.buttons["gearshape"].isHittable { dead.append("첫 화면 카드 공유: 눌러도 반응 없음") }
        else { if app.buttons["닫기"].exists { app.buttons["닫기"].tap() } else { app.swipeDown(velocity: .fast) } }
        sleep(1)
        XCTAssertTrue(app.buttons["gearshape"].waitForExistence(timeout: 3))
        XCTAssertTrue(dead.isEmpty, dead.joined(separator: "\n"))
    }

    /// 생각 꺼내기 · 어떤 것부터 화면의 취소가 첫 화면으로 돌아가고, 쓴 것을 만들지 않는다.
    func test04_CancelFromDumpDoesNotCreate() {
        launchToHome()
        let a = "취소할 줄 \(uid())"
        app.buttons["생각 꺼내기"].firstMatch.tap()
        app.textViews.firstMatch.typeText(a)
        app.navigationBars.buttons["취소"].tap(); sleep(1)
        snap("꺼내기-취소")
        print("=== DUMP cancel ===\n\(app.debugDescription)\n=== END ===")
        let confirm = app.buttons.matching(NSPredicate(format: "label CONTAINS '버리' OR label CONTAINS '삭제'")).firstMatch
        if confirm.exists { confirm.tap(); sleep(1) }
        XCTAssertTrue(app.buttons["gearshape"].isHittable, "취소했는데 첫 화면으로 돌아오지 않았다")
        XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", a)).firstMatch.exists, "취소했는데 쓴 줄이 남았다")
    }
}
