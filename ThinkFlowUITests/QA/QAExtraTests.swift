import XCTest

/// 첫 실행 안내 · Pro 요금 선택지 · 백업 화면(한국어 고정).
final class QAExtraTests: QABase {

    /// 첫 실행 안내를 끝까지 따라가면 연습 글은 남지 않고, 첫 생각 꺼내기로 이어지며, 다시 켜면 안내가 다시 뜨지 않는다.
    func test01_OnboardingFullPath() {
        app.launch()
        let start = app.buttons["여기서 끊어두기"]
        XCTAssertTrue(start.waitForExistence(timeout: 6), "첫 실행 안내가 뜨지 않았다")
        start.tap()
        let tv = app.textViews["지금 이어지는 생각"]
        XCTAssertTrue(tv.waitForExistence(timeout: 5))
        let practice = "연습 문장 \(uid())"
        tv.typeText(practice)
        app.buttons["이어 썼어요"].tap()
        let first = app.buttons["첫 생각 꺼내기"]
        XCTAssertTrue(first.waitForExistence(timeout: 5), "안내 마지막 화면이 없다")
        first.tap(); sleep(1)
        XCTAssertTrue(app.textViews["생각 꺼내기 입력란"].waitForExistence(timeout: 5), "첫 생각 꺼내기를 눌렀는데 입력 칸이 열리지 않았다")
        app.navigationBars.buttons["취소"].tap(); sleep(1)
        let leftover = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", practice)).firstMatch
        XCTAssertFalse(leftover.exists, "연습이라 저장하지 않는다고 했는데 연습 글이 남았다")
        relaunch(); sleep(2)
        XCTAssertFalse(app.buttons["여기서 끊어두기"].exists, "안내를 끝냈는데 다시 켜자 안내가 또 뜬다")
        XCTAssertTrue(app.buttons["gearshape"].isHittable)
    }

    /// Pro 안내의 요금 선택지를 모은다(결제는 누르지 않음, '다른 기간 보기'만 편다). 스토어 설명은 주·월·연 구독과 평생 구매를 약속한다.
    func test02_ProPlanOptions() {
        launchToHome()
        app.buttons["gearshape"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH '이어생각 Pro'")).firstMatch.tap(); sleep(3)
        var seen = Set<String>()
        for _ in 0..<4 {
            for e in app.descendants(matching: .any).allElementsBoundByIndex where e.exists && !e.label.isEmpty && (e.label.contains("구독") || e.label.contains("평생") || e.label.contains("/") || e.label.contains("₩") || e.label.contains("$")) { seen.insert(e.label) }
            let more = app.buttons.matching(NSPredicate(format: "label CONTAINS '다른 기간'")).firstMatch
            if more.exists && more.isHittable { more.tap(); sleep(2) }
            app.swipeUp(); sleep(1)
        }
        snap("Pro-아래")
        print("PLANS: \(seen.sorted().joined(separator: " | "))")
        let all = seen.joined(separator: " ")
        XCTAssertTrue(all.contains("연"), "연 구독이 없다")
        XCTAssertTrue(all.contains("평생"), "평생 구매가 없다")
        XCTAssertTrue(all.contains("월"), "스토어는 월 구독을 약속하는데 Pro 화면에 없다")
        XCTAssertTrue(all.contains("주"), "스토어는 주 구독을 약속하는데 Pro 화면에 없다")
    }

    /// 백업 및 복원 화면이 열리고 돌아올 수 있다(복원 실행은 하지 않음).
    func test03_BackupScreenOpens() {
        launchToHome()
        createThread(["백업할 생각 \(uid())"])
        app.buttons["gearshape"].tap(); sleep(1)
        app.swipeUp(); sleep(1)
        let b = app.buttons["백업 및 복원"]
        XCTAssertTrue(b.waitForExistence(timeout: 3), "설정에 백업 및 복원이 없다")
        b.tap(); sleep(2)
        snap("백업-열림")
        print("=== DUMP backup ===\n\(app.debugDescription)\n=== END ===")
        XCTAssertFalse(app.buttons["백업 및 복원"].isHittable, "백업 및 복원을 눌러도 반응이 없다")
        let back = app.navigationBars.buttons["BackButton"]
        XCTAssertTrue(back.exists, "백업 화면에서 돌아갈 버튼이 없다"); back.tap(); sleep(1)
        XCTAssertTrue(app.navigationBars["설정"].exists)
    }

    /// 이어 쓰기 화면: 글을 쓰는 동안 '잠금 화면에도 생각 시간 띄우기' 버튼이 키보드에 가려지지 않는다.
    func test04_LockScreenTimerButtonNotUnderKeyboard() {
        launchToHome()
        let a = "키보드 확인 \(uid())"
        createThread([a])
        openThread(a)
        app.buttons.matching(identifier: "이어서 생각하기").allElementsBoundByIndex.filter { $0.frame.minY > 600 }.first!.tap()
        let kb = app.keyboards.firstMatch
        XCTAssertTrue(kb.waitForExistence(timeout: 5), "글쓰기 칸에 키보드가 올라오지 않았다")
        let lock = app.buttons["잠금 화면에도 생각 시간 띄우기"]
        XCTAssertTrue(lock.waitForExistence(timeout: 3), "잠금 화면 버튼이 없다")
        snap("이어쓰기-키보드")
        // 키보드 몸체 위의 추천 단어 줄(SystemInputAssistantView)까지 키보드로 본다
        let bar = app.otherElements["SystemInputAssistantView"]
        let top = bar.exists && bar.frame.height > 0 ? min(bar.frame.minY, kb.frame.minY) : kb.frame.minY
        print("LOCKBTN \(lock.frame) KB \(kb.frame) BAR \(bar.exists ? bar.frame : .zero)")
        XCTAssertLessThanOrEqual(lock.frame.maxY, top + 1, "잠금 화면 버튼(\(lock.frame))이 키보드(위 끝 \(top)) 뒤에 가려진다")
    }
}
