//
//  ThinkFlowRoadmap.swift
//  ThinkFlow
//
//  **앞으로 만들 것**의 원본. 설정 ▸ 앞으로 만들 기능(`LeeoRoadmapView`)이 이 목록을 그대로 보여 준다.
//
//  ⚠️ 개발하다 "이건 다음에" 가 생기면 **여기에 한 줄을 더한다.** 코드의 TODO 주석으로만 남기지 않는다.
//     - 새 항목: `.planned`. 손대기 시작하면 `.building`. 내보내면 `.shipped("1.1.0")`.
//     - id 는 한 번 정하면 바꾸지 않는다(문구는 바꿔도 된다). 다른 앱과 같은 피처는 같은 id 를 쓴다.
//     - 문구는 사용자 말로 쓴다(내부 이름 · 기술 용어 금지). 영어는 ThinkFlow/Localizable.xcstrings 에 넣는다
//       (한국어 전용 앱이라 카탈로그에는 이 화면 문구만 있다 — 영어가 빠지면 영어 쓰는 사람에게 한국어가 보인다).
//     - 사용자에게 보일 만한 것만 적는다. 리팩터링 · 시험 · 빌드 설정은 `.sprintcommander/tasks.json` 의 몫이다.
//

import SwiftUI
import LeeoKit

extension ThinkFlowSpec {
    static var roadmap: [LeeoRoadmapItem] {[
        // 새 디자인 미리 써 보기 스위치 (기본 꺼짐). 문구는 LeeoKit 이 모든 언어로 갖고 있다.
        .newDesign(),
        // MARK: 다음에 만들어요
        .init(id: "a11y.voiceover", status: .building,
              title: NSLocalizedString("VoiceOver로 더 편하게", comment: "Roadmap item: VoiceOver"),
              detail: NSLocalizedString("화면 읽기 기능이 단추와 내용을 빠짐없이, 알맞은 순서로 읽어 줘요.", comment: "Roadmap item detail: VoiceOver")),
        .init(id: "a11y.largetext", status: .building,
              title: NSLocalizedString("큰 글씨에 맞춘 화면", comment: "Roadmap item: larger text layouts"),
              detail: NSLocalizedString("글자 크기를 키워도 잘리지 않고 보기 좋게 다시 배치돼요.", comment: "Roadmap item detail: larger text layouts")),
        .init(id: "a11y.contrast", status: .building,
              title: NSLocalizedString("보기 편한 색과 대비", comment: "Roadmap item: colors and contrast"),
              detail: NSLocalizedString("대비를 높이거나 색을 구별하기 어려워도 내용을 알아볼 수 있어요.", comment: "Roadmap item detail: colors and contrast")),
        .init(id: "a11y.motion", status: .building,
              title: NSLocalizedString("움직임 줄이기", comment: "Roadmap item: reduce motion"),
              detail: NSLocalizedString("움직임 줄이기를 켜면 화면 효과가 차분해져요.", comment: "Roadmap item detail: reduce motion")),
        .init(id: "top.pick", status: .shipped("2026.52.1"),
              title: NSLocalizedString("먼저 생각할 것 맨 위에 두기", comment: "Roadmap item: pick which thought sits at the top of Home"),
              detail: NSLocalizedString("생각을 길게 눌러 맨 위에 두면 그 생각부터 이어 가요.", comment: "Roadmap item detail: pick which thought sits at the top of Home")),
        .init(id: "entry.reorder", status: .planned,
              title: NSLocalizedString("생각 순서 바꾸기", comment: "Roadmap item: reorder notes inside a thought"),
              detail: NSLocalizedString("적어 둔 글을 길게 눌러 위아래로 옮겨요.", comment: "Roadmap item detail: reorder notes inside a thought")),
        .init(id: "entry.color", status: .planned,
              title: NSLocalizedString("생각에 색 입히기", comment: "Roadmap item: color notes"),
              detail: NSLocalizedString("글마다 색을 입혀 한눈에 구별해요.", comment: "Roadmap item detail: color notes")),
        .init(id: "board", status: .planned,
              title: NSLocalizedString("펼쳐 보고 묶어 찾기", comment: "Roadmap item: board view and grouping"),
              detail: NSLocalizedString("생각을 옆으로 펼쳐 한눈에 보고, 묶어 두어 쉽게 찾아요.", comment: "Roadmap item detail: board view and grouping")),
        .init(id: "a11y.keyboard", status: .planned,
              title: NSLocalizedString("키보드로 조작하기", comment: "Roadmap item: keyboard control"),
              detail: NSLocalizedString("아이패드에서 키보드만으로 생각을 적고 이어 갈 수 있어요.", comment: "Roadmap item detail: keyboard control")),
        .init(id: "lang.english", status: .shipped("1.0"),
              title: NSLocalizedString("영어 지원", comment: "Roadmap item: English"),
              detail: NSLocalizedString("앱을 영어로도 쓸 수 있어요.", comment: "Roadmap item detail: English")),
        .init(id: "lang.more", status: .shipped("1.0"),
              title: NSLocalizedString("더 많은 언어", comment: "Roadmap item: more languages"),
              detail: NSLocalizedString("더 많은 나라 말로 앱을 쓸 수 있게 해요.", comment: "Roadmap item detail: more languages")),
        .init(id: "onboarding", status: .shipped("2026.50.1"),
              title: NSLocalizedString("처음 쓰는 분을 위한 안내", comment: "Roadmap item: first-run guide"),
              detail: NSLocalizedString("처음 열었을 때 무엇을 할 수 있는지 짧게 보여 줘요.", comment: "Roadmap item detail: first-run guide")),
        .init(id: "whatsnew", status: .planned,
              title: NSLocalizedString("업데이트 소식", comment: "Roadmap item: what's new after an update"),
              detail: NSLocalizedString("업데이트 뒤 처음 열 때 무엇이 새로 생겼는지 알려 줘요.", comment: "Roadmap item detail: what's new after an update")),
        .init(id: "tips", status: .planned,
              title: NSLocalizedString("쓰는 요령 알려 주기", comment: "Roadmap item: tips"),
              detail: NSLocalizedString("알아 두면 편한 기능을 알맞은 때에 살짝 알려 줘요.", comment: "Roadmap item detail: tips")),
        .init(id: "haptics", status: .planned,
              title: NSLocalizedString("손끝으로 느끼는 반응", comment: "Roadmap item: haptics"),
              detail: NSLocalizedString("생각을 남기거나 이어 갈 때 가볍게 떨려서 알려 줘요.", comment: "Roadmap item detail: haptics")),
        .init(id: "shortcuts", status: .shipped("1.0.2"),
              title: NSLocalizedString("Siri와 단축어", comment: "Roadmap item: Siri and Shortcuts"),
              detail: NSLocalizedString("Siri에게 말하거나 단축어로 바로 생각을 적어요.", comment: "Roadmap item detail: Siri and Shortcuts")),
        .init(id: "siri-ai", status: .planned,
              title: NSLocalizedString("앱 이름 없이 Siri에게", comment: "Roadmap item: Siri understands requests without the app name"),
              detail: NSLocalizedString("Siri에게 앱 이름 없이 말해도 내 생각을 찾아 열고, 떠오른 생각을 받아 적어요.", comment: "Roadmap item detail: Siri understands requests without the app name")),
        .init(id: "sync.icloud", status: .planned,
              title: NSLocalizedString("기기 간 동기화", comment: "Roadmap item: sync across devices"),
              detail: NSLocalizedString("아이폰과 아이패드에서 같은 생각을 이어서 써요.", comment: "Roadmap item detail: sync across devices")),
        .init(id: "backup", status: .planned,
              title: NSLocalizedString("백업 다시 불러오기", comment: "Roadmap item: restore from backup file"),
              detail: NSLocalizedString("내보낸 파일을 다시 불러와 생각을 되살려요.", comment: "Roadmap item detail: restore from backup file")),
        .init(id: "lock.faceid", status: .planned,
              title: NSLocalizedString("Face ID 잠금", comment: "Roadmap item: Face ID lock"),
              detail: NSLocalizedString("Face ID나 Touch ID로 앱을 잠가 내 생각을 지켜요.", comment: "Roadmap item detail: Face ID lock")),
        .init(id: "notifications", status: .planned,
              title: NSLocalizedString("알림", comment: "Roadmap item: notifications"),
              detail: NSLocalizedString("멈춰 둔 생각을 잊지 않도록 알맞은 때에 다시 알려 줘요.", comment: "Roadmap item detail: notifications")),
        .init(id: "fold", status: .planned,
              title: NSLocalizedString("펼치는 아이폰 화면", comment: "Roadmap item: foldable iPhone layout"),
              detail: NSLocalizedString("펼치는 아이폰에서 넓은 화면을 두 쪽으로 나눠 써요.", comment: "Roadmap item detail: foldable iPhone layout")),
        .init(id: "data.delete", status: .planned,
              title: NSLocalizedString("내 데이터 한 번에 지우기", comment: "Roadmap item: delete all my data"),
              detail: NSLocalizedString("원하면 앱 안에서 내 생각을 모두 지울 수 있어요.", comment: "Roadmap item detail: delete all my data")),
        .init(id: "autosave", status: .planned,
              title: NSLocalizedString("쓰던 생각 이어서 쓰기", comment: "Roadmap item: keep a half-written thought"),
              detail: NSLocalizedString("생각을 적다가 앱이 꺼져도 쓰던 내용이 남아 있어요.", comment: "Roadmap item detail: keep a half-written thought")),
    ]}
}

// MARK: - 화면

/// 설정 ▸ 앞으로 만들 기능. "이런 기능이 있으면 좋겠어요" 는 기능 제안으로 시작하는 피드백 창을 연다.
struct RoadmapScreen: View {
    @State private var showFeedback = false

    var body: some View {
        LeeoRoadmapView<ThinkFlowSpec>(onSuggest: { showFeedback = true })
            // 피사계 심도: 제안 창이 뜬 동안 목록이 뒤로 물러난다
            .leeoDepth(showFeedback)
            .sheet(isPresented: $showFeedback) {
                // LeeoFeedbackView 는 자기 NavigationStack 과 닫기 단추를 갖고 있다 — 감싸지 않는다.
                LeeoFeedbackView<ThinkFlowSpec>(initialType: .feature)
            }
    }
}
