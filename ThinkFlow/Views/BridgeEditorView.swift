import SwiftUI
import LeeoKit

// MARK: - 여기서 끊어두기 (줄기 화면의 단추 · 이어 쓰기의 마지막 단계가 같이 쓴다)

/// 방금 쓴 생각(회색, 어제가 될 것) 아래에 다음에 이을 문장(주황, 오늘이 될 것)을 적는다.
struct BridgeComposer: View {
    /// 방금 쓴 생각. 없으면 그 칸은 보이지 않는다.
    let lastThought: String?
    @Binding var text: String
    var focus: FocusState<Bool>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let lastThought, !lastThought.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        DayPill()
                        Text("방금 쓴 생각", comment: "Bridge screen: label above the thought the user just wrote")
                            .font(.footnote.weight(.semibold))
                    }
                    Text(lastThought)
                        .font(.subheadline)
                        .lineSpacing(3)
                        .lineLimit(4)
                }
                .foregroundStyle(Color.subInk)
                .accessibilityElement(children: .combine)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    ThoughtSymbol(kind: .bridge, size: 24)
                        .accessibilityHidden(true)
                    Text("다음에 이 문장부터", comment: "Bridge screen: label of the field for the sentence to resume from next time")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Color.bridgeText)
                }
                TextEditor(text: $text)
                    .focused(focus)
                    .frame(minHeight: 96)
                    .scrollContentBackground(.hidden)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .lineSpacing(4)
                    .padding(.leading, -5)
                    .accessibilityLabel("끊어둔 문장")
                    .accessibilityHint("다음에 이어서 생각할 미완성 문장을 적습니다")
                    .overlay(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("예: \"숏폼이 뇌를 망치는 이유는 보상 주기 때문인데, 그렇다면—\"")
                                .font(.body)
                                .foregroundStyle(Color.subInk)
                                .padding(.top, 8)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
            }
            .padding(14)
            .background(Color.bridgeSoft, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.bridge, lineWidth: 1.5))

            Text("막혀서 멈추는 게 아니라, 아직 쓸 게 있을 때 여기서 끊어두세요.\n다음에 열면 뇌가 자동으로 이어받습니다.")
                .font(.footnote)
                .foregroundStyle(Color.subInk)
                .lineSpacing(3)
        }
    }
}

/// 키보드 위에 붙는 큰 단추 하나.
struct BridgeSaveBar: View {
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("끊어두고 닫기", comment: "Bridge screen: saves the sentence and closes")
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(!isEnabled)
        .padding(.horizontal, PostMetrics.side)
        .padding(.vertical, 8)
        .background(Color.appBackground)
    }
}

struct BridgeEditorView: View {

    @Environment(ThoughtStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let thread: ThoughtThread

    @State private var nextStartingPoint = ""
    @FocusState private var isFocused: Bool
    /// 새 디자인 미리 써 보기. 꺼져 있으면 지금 화면(LegacyScreens.swift)을 그린다.
    @AppStorage(LeeoPreview.key("design.new")) private var newDesign = false

    private var hasContent: Bool {
        !nextStartingPoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        if newDesign {
            newBody
        } else {
            LegacyBridgeEditorView(thread: thread)
        }
    }

    private var newBody: some View {
        NavigationStack {
            ScrollView {
                BridgeComposer(lastThought: thread.lastEntry?.content, text: $nextStartingPoint, focus: $isFocused)
                    .padding(.horizontal, PostMetrics.side)
                    .padding(.vertical, 16)
            }
            .background(Color.appBackground)
            .navigationTitle("여기서 끊어두기")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .barLeading) {
                    Button("취소", systemImage: "xmark") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                BridgeSaveBar(isEnabled: hasContent) {
                    store.updateBridge(
                        for: thread.id,
                        nextQuestion: nextStartingPoint.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                    dismiss()
                }
            }
            .onAppear {
                nextStartingPoint = thread.bridge.nextQuestion
                isFocused = true
            }
        }
    }
}

#Preview {
    BridgeEditorView(thread: ThoughtThread.sampleThreads[0])
        .environment(ThoughtStore())
}
