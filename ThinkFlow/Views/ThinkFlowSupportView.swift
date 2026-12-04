import SwiftUI
import LeeoKit

struct ThinkFlowSupportView: View {
    @AppStorage(PostTextSize.key) private var textSize = PostTextSize.system
    @State private var proSheet: ProSettingsSheet?

    var body: some View {
        NavigationStack {
            List {
                ProSettingsSection(sheet: $proSheet)
                    .listRowBackground(Color.card)
                Section {
                    Picker("글자 크기", selection: $textSize) {
                        ForEach(PostTextSize.allCases) { size in
                            Text(size.label).tag(size)
                        }
                    }
                }
                .listRowBackground(Color.card)
                Section {
                    // 앞으로 만들 기능 — 원본은 ThinkFlowRoadmap.swift
                    NavigationLink(LeeoRoadmapText.entry) { RoadmapScreen() }
                    LeeoShareAppLink<ThinkFlowSpec>()
                    LeeoTipJarLink<ThinkFlowSpec>(tipJar: ThinkFlowTip.tipJar)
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
