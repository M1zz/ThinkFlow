import SwiftUI
import LeeoKit

struct ThinkFlowSupportView: View {
    @AppStorage(PostTextSize.key) private var textSize = PostTextSize.system
    @State private var proSheet: ProSettingsSheet?

    var body: some View {
        NavigationStack {
            List {
                // 요금제와 응원: Pro, 내 회원 카드, 개발자 응원하기, 선물하기, 구매 복원
                ProSettingsSection(sheet: $proSheet) {
                    // 내 회원 카드 - 요금제 · 응원 중 높은 쪽의 등급. 등급이 있을 때만 선다.
                    LeeoMemberCardRow<ThinkFlowSpec>()
                    LeeoTipJarLink<ThinkFlowSpec>(tipJar: ThinkFlowTip.tipJar)
                    if let first = ProStore.shared.store.gifts.first, let last = ProStore.shared.store.gifts.last {
                        GiftLink(first: first, last: last, gifts: ProStore.shared.store.gifts)
                    }
                }
                .listRowBackground(Color.card)
                Section {
                    Picker("글자 크기", selection: $textSize) {
                        ForEach(PostTextSize.allCases) { size in
                            Text(size.label).tag(size)
                        }
                    }
                }
                .listRowBackground(Color.card)
                // 정한 시간에 어제 끊어 둔 문장 — 무료 (→ ComebackReminder.swift)
                Section {
                    ComebackReminderRows(title: "끊어 둔 문장 알림")
                }
                .listRowBackground(Color.card)
                Section {
                    // 앞으로 만들 기능 — 원본은 ThinkFlowRoadmap.swift
                    NavigationLink(LeeoRoadmapText.entry) { RoadmapScreen() }
                    LeeoShareAppLink<ThinkFlowSpec>()
                    LeeoSupportSection<ThinkFlowSpec>()
                } header: {
                    Text("지원")
                }
                .listRowBackground(Color.card)
            }
            .scrollContentBackground(.hidden)
            .background(Color.appBackground)
            .proSettingsSheets($proSheet)
            .navigationTitle("설정")
            .inlineNavigationTitle()
        }
    }
}

// MARK: - 선물하기

/// 설정 ▸ Pro 선물하기. 들어가면 기간(1개월 · 1년)을 고르고 선물하는 한 화면이다(LeeoKit `LeeoGiftPickerView`).
/// ⚠️ 상품이 App Store 에서 와야 줄이 선다(`isAvailable`). 이미 보냈거나 결제만 되고 코드를 못 받은 선물이 있으면 늘 선다.
/// ⚠️ 선물 엔진은 따로 지켜본다 — 상품은 앱이 뜬 뒤에 온다. 적힌 순서대로 불러오므로 마지막이 오면 다 온 것이다.
/// ⚠️ 문구는 모두 LeeoKit 카탈로그(`LeeoGiftText`)에 있다.
private struct GiftLink: View {
    @ObservedObject var first: LeeoGiftStore
    @ObservedObject var last: LeeoGiftStore
    let gifts: [LeeoGiftStore]
    @State private var showSupport = false

    private var senders: [LeeoGiftStore] {
        gifts.filter { $0.isAvailable || $0.pendingCount > 0 || !$0.sentGifts.isEmpty }
    }

    var body: some View {
        let senders = self.senders
        if !senders.isEmpty {
            NavigationLink {
                LeeoGiftPickerView<ThinkFlowSpec>(gifts: senders, showsRedeemLink: false,
                                                  onContactSupport: { showSupport = true })
                    .sheet(isPresented: $showSupport) {
                        NavigationStack {
                            LeeoFeedbackView<ThinkFlowSpec>(initialType: .bug,
                                                            extraInfo: gifts.flatMap(\.supportLines),
                                                            initialCategory: .purchase)
                        }
                    }
            } label: {
                Label(LeeoGiftText.sendEntry, systemImage: "gift")
            }
        }
    }
}
