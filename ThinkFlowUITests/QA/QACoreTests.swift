import XCTest

/// 스토어 설명이 약속한 핵심 기능을 첫 화면에서 결과까지 따라간다(한국어 고정).
final class QACoreTests: QABase {

    /// 생각 꺼내기: 여러 줄을 적으면 고른 줄은 생각 스레드, 나머지는 보관된다. 껐다 켜도 남는다.
    func test01_BrainDumpBecomesThreadAndPersists() {
        launchToHome()
        let a = "산책 생각 \(uid())", b = "책 생각 \(uid())"
        createThread([a, b])
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS ','", a)).firstMatch.waitForExistence(timeout: 5), "고른 줄이 생각 카드가 되지 않았다")
        XCTAssertTrue(app.buttons[b].exists, "고르지 않은 줄이 '아직 정리 안 된 생각들'에 없다")
        relaunch()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS ','", a)).firstMatch.waitForExistence(timeout: 5), "다시 켠 뒤 생각 카드가 사라졌다")
        XCTAssertTrue(app.buttons[b].waitForExistence(timeout: 3), "다시 켠 뒤 보관한 줄이 사라졌다")
    }

    /// 보관한 줄을 탭 한 번으로 이어 갈 생각으로 만든다.
    func test02_ArchivedLineTapBecomesThread() {
        launchToHome()
        let a = "첫 줄 \(uid())", b = "나중 줄 \(uid())"
        createThread([a, b])
        let line = app.buttons[b]
        XCTAssertTrue(line.waitForExistence(timeout: 5))
        line.tap(); sleep(2)
        snap("보관줄-탭")
        print("=== DUMP archived-tap ===\n\(app.debugDescription)\n=== END ===")
        if app.buttons["BackButton"].exists { app.buttons["BackButton"].tap(); sleep(1) }
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS ','", b)).firstMatch.waitForExistence(timeout: 5), "보관한 줄을 탭했는데 생각 카드가 되지 않았다")
    }

    /// 이어서 생각하기: 생각을 덧붙이면 스레드에 쌓이고, 껐다 켜도 남는다.
    func test03_ContinueThoughtAppendsAndPersists() {
        launchToHome()
        let a = "이어갈 생각 \(uid())", more = "덧붙인 생각 \(uid())"
        createThread([a])
        openThread(a)
        let bottom = app.buttons.matching(identifier: "이어서 생각하기").allElementsBoundByIndex.filter { $0.frame.minY > 600 }.first
        XCTAssertNotNil(bottom); bottom!.tap()
        let tv = app.textViews["지금 이어지는 생각"]
        XCTAssertTrue(tv.waitForExistence(timeout: 5))
        tv.typeText(more)
        let next = app.navigationBars.buttons["다음"]
        XCTAssertTrue(next.isEnabled, "글을 적었는데 '다음'이 켜지지 않는다")
        next.tap(); sleep(2)
        snap("이어쓰기-다음")
        print("=== DUMP after-next ===\n\(app.debugDescription)\n=== END ===")
        // 다음 뒤에 끊어둔 문장을 묻는 단계가 있으면 건너뛴다/저장한다
        for label in ["나중에", "건너뛰기", "완료", "저장"] where app.buttons[label].exists && app.buttons[label].isHittable {
            app.buttons[label].tap(); sleep(1); break
        }
        XCTAssertTrue(app.staticTexts[more].waitForExistence(timeout: 5), "덧붙인 생각이 스레드에 보이지 않는다")
        relaunch()
        openThread(a)
        XCTAssertTrue(app.staticTexts[more].waitForExistence(timeout: 5), "다시 켠 뒤 덧붙인 생각이 사라졌다")
        XCTAssertTrue(app.staticTexts["2개 생각"].exists, "생각 수가 2개로 보이지 않는다")
    }

    /// 끊어둔 문장: 남기면 스레드에 보이고, 다시 켜면 첫 화면 맨 위에서 기다린다.
    func test04_BridgeSentenceWaitsOnTop() {
        launchToHome()
        let a = "끊을 생각 \(uid())", bridge = "그렇다면 다음은 \(uid())"
        createThread([a])
        openThread(a)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH '끊어둔 문장'")).firstMatch.tap()
        let tv = app.textViews["끊어둔 문장"]
        XCTAssertTrue(tv.waitForExistence(timeout: 5))
        tv.typeText(bridge)
        let save = app.buttons["저장"]
        XCTAssertTrue(save.isEnabled, "문장을 적었는데 저장이 켜지지 않는다")
        save.tap(); sleep(1)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", bridge)).firstMatch.waitForExistence(timeout: 5), "저장한 끊어둔 문장이 스레드에 없다")
        relaunch()
        sleep(2)
        snap("끊어둔문장-다시켬")
        print("=== DUMP home-after-bridge ===\n\(app.debugDescription)\n=== END ===")
        let onHome = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", bridge)).firstMatch
        XCTAssertTrue(onHome.waitForExistence(timeout: 5), "다시 켠 첫 화면에 끊어둔 문장이 없다")
        let entry = app.buttons["생각 꺼내기"].firstMatch
        XCTAssertLessThan(onHome.frame.minY, entry.frame.minY + 400, "끊어둔 문장이 첫 화면 위쪽에 있지 않다")
    }

    /// 정리 단계: 메모 → 핵심으로 바꾸면 남는다.
    func test05_LevelChangePersists() {
        launchToHome()
        let a = "다듬을 생각 \(uid())"
        createThread([a])
        openThread(a)
        app.buttons["정리 단계, 현재 메모"].tap()
        let key = app.buttons["핵심 · 핵심만 추림"]
        XCTAssertTrue(key.waitForExistence(timeout: 3)); key.tap(); sleep(1)
        XCTAssertTrue(app.buttons["정리 단계, 현재 핵심"].waitForExistence(timeout: 3), "단계가 핵심으로 바뀌지 않았다")
        relaunch()
        openThread(a)
        XCTAssertTrue(app.buttons["정리 단계, 현재 핵심"].waitForExistence(timeout: 5), "다시 켠 뒤 단계가 핵심으로 남지 않았다")
    }

    /// 생각 고치기: 수정한 글이 남는다.
    func test06_EditThoughtPersists() {
        launchToHome()
        let a = "고칠 생각 \(uid())", tail = " 고침"
        createThread([a])
        openThread(a)
        app.buttons["수정"].firstMatch.tap(); sleep(1)
        snap("수정-열림")
        let tv = app.textViews.firstMatch
        XCTAssertTrue(tv.waitForExistence(timeout: 5), "수정 화면에 입력 칸이 없다")
        tv.tap()
        tv.typeText(tail)
        print("=== DUMP edit ===\n\(app.debugDescription)\n=== END ===")
        let save = ["저장", "완료"].map { app.buttons[$0] }.first { $0.exists }
        XCTAssertNotNil(save, "수정 화면에 저장 버튼이 없다"); save!.tap(); sleep(1)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", a + tail)).firstMatch.waitForExistence(timeout: 5), "고친 글이 보이지 않는다")
        relaunch()
        openThread(a)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", a + tail)).firstMatch.waitForExistence(timeout: 5), "다시 켠 뒤 고친 글이 남지 않았다")
    }

    /// 자료 붙이기: 내 생각과 구분된 자료로 붙는다.
    func test07_AttachReference() {
        launchToHome()
        let a = "자료 붙일 생각 \(uid())", ref = "검색 결과 \(uid())"
        createThread([a])
        openThread(a)
        app.buttons.matching(identifier: "이어서 생각하기").allElementsBoundByIndex.filter { $0.frame.minY > 600 }.first!.tap()
        let attach = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '조사 결과·자료 붙이기'")).firstMatch
        XCTAssertTrue(attach.waitForExistence(timeout: 5)); attach.tap(); sleep(1)
        snap("자료-열림")
        print("=== DUMP ref ===\n\(app.debugDescription)\n=== END ===")
        let tv = app.textViews.allElementsBoundByIndex.last { $0.exists && $0.isHittable }
        XCTAssertNotNil(tv, "자료 입력 칸이 없다")
        tv!.tap(); tv!.typeText(ref)
        print("=== DUMP ref-typed ===\n\(app.debugDescription)\n=== END ===")
        let done = ["붙이기", "저장", "완료", "추가", "다음"].map { app.buttons[$0] }.first { $0.exists && $0.isEnabled }
        XCTAssertNotNil(done, "자료 저장 버튼이 없다"); done!.tap(); sleep(1)
        if app.navigationBars.buttons["다음"].exists && app.navigationBars.buttons["다음"].isEnabled { app.navigationBars.buttons["다음"].tap(); sleep(1) }
        for label in ["나중에", "건너뛰기"] where app.buttons[label].exists { app.buttons[label].tap(); sleep(1); break }
        snap("자료-저장후")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", ref)).firstMatch.waitForExistence(timeout: 5), "붙인 자료가 스레드에 보이지 않는다")
        relaunch()
        openThread(a)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", ref)).firstMatch.waitForExistence(timeout: 5), "다시 켠 뒤 자료가 사라졌다")
    }

    /// 삭제: 지운 생각은 다시 켜도 없다.
    func test08_DeleteThreadPersists() {
        launchToHome()
        let a = "지울 생각 \(uid())", keep = "남길 생각 \(uid())"
        createThread([keep]); createThread([a])
        openThread(a)
        app.buttons["더 보기"].tap()
        let del = app.buttons["삭제"]
        XCTAssertTrue(del.waitForExistence(timeout: 3)); del.tap(); sleep(1)
        snap("삭제-확인")
        let confirm = app.alerts.buttons["삭제"].exists ? app.alerts.buttons["삭제"] : app.sheets.buttons["삭제"]
        if confirm.exists { confirm.tap() } else if app.buttons.matching(identifier: "삭제").count > 0 { app.buttons.matching(identifier: "삭제").allElementsBoundByIndex.last?.tap() }
        sleep(1)
        let card = NSPredicate(format: "label CONTAINS %@ AND label CONTAINS ','", a)
        XCTAssertFalse(app.buttons.matching(card).firstMatch.waitForExistence(timeout: 2), "지운 생각이 첫 화면에 남아 있다")
        relaunch(); sleep(1)
        XCTAssertFalse(app.buttons.matching(card).firstMatch.exists, "다시 켠 뒤 지운 생각이 되살아났다")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS ','", keep)).firstMatch.exists, "지우지 않은 생각까지 사라졌다")
    }

    /// 내보내기: 생각이 있으면 마크다운·JSON으로 내보낼 길이 열린다(실제 공유는 하지 않음).
    func test09_ExportOffersMarkdownAndJSON() {
        launchToHome()
        XCTAssertFalse(app.buttons["내보내기"].isEnabled, "생각이 없는데 내보내기가 켜져 있다")
        createThread(["내보낼 생각 \(uid())"])
        let ex = app.buttons["내보내기"]
        XCTAssertTrue(ex.isEnabled, "생각이 있는데 내보내기가 꺼져 있다")
        ex.tap(); sleep(2)
        snap("내보내기-열림")
        print("=== DUMP export ===\n\(app.debugDescription)\n=== END ===")
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any.matching(NSPredicate(format: "label CONTAINS[c] '마크다운' OR label CONTAINS[c] 'Markdown'")).firstMatch.exists, "마크다운 내보내기가 없다")
        XCTAssertTrue(any.matching(NSPredicate(format: "label CONTAINS[c] 'JSON'")).firstMatch.exists, "JSON 내보내기가 없다")
    }

    /// 무료는 생각 다섯 개까지: 여섯 번째에서 Pro 안내가 나온다(결제는 누르지 않음).
    func test10_FreeLimitFiveThoughts() {
        launchToHome()
        for i in 1...5 { createThread(["한도 \(i) \(uid())"]) }
        let cards = app.buttons.matching(NSPredicate(format: "label CONTAINS '한도 ' AND label CONTAINS ','"))
        XCTAssertEqual(cards.count, 5, "다섯 개를 만들었는데 카드 수가 다르다")
        let entry = app.buttons["생각 꺼내기"].firstMatch
        entry.tap()
        app.textViews.firstMatch.typeText("한도 6 \(uid())")
        app.navigationBars.buttons.element(boundBy: 1).tap(); sleep(2)
        snap("여섯번째")
        print("=== DUMP sixth ===\n\(app.debugDescription)\n=== END ===")
        let pick = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '한도 6'")).firstMatch
        if pick.exists && pick.isHittable {
            pick.tap()
            app.buttons["이걸로 시작하기"].tap(); sleep(2)
        }
        let pro = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Pro'")).firstMatch
        XCTAssertTrue(pro.waitForExistence(timeout: 5), "여섯 번째 생각에서 Pro 안내가 나오지 않았다")
        snap("Pro-안내")
    }
}
