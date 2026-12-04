import SwiftUI

struct EntryRowView: View {

    let entry: ThoughtEntry
    /// 아래에 이어지는 글이 있으면 얼굴 아래로 선을 잇는다.
    var connectsDown = false
    /// 어느 글에 단 답글인가 — 깊이만큼 들여 쓰고 윗글에서 내려오는 선을 잇는다 (→ ThreadGuides).
    var depth = 0
    var guides: [Bool] = []
    /// 이 글에 바로 달린 답글 수.
    var replyCount = 0
    /// 이 글에 답글 달기.
    var onReply: (() -> Void)?
    var onLayerChange: ((Int) -> Void)?
    var onEdit: (() -> Void)?
    var onDelete: (() -> Void)?

    // 레이어(Progressive Summarization) 메타데이터
    static let layerNames = [String(localized: "메모"), String(localized: "정리"), String(localized: "핵심"), String(localized: "요약")]
    static let layerHints = [String(localized: "날것의 생각"), String(localized: "한 번 정리함"), String(localized: "핵심만 추림"), String(localized: "최종 요약")]

    /// 내 생각은 '나', 붙여 둔 자료는 그 출처가 글쓴이다.
    private var authorName: String {
        entry.isReference ? (entry.source ?? String(localized: "자료")) : String(localized: "나")
    }

    private var avatarSize: CGFloat {
        depth == 0 ? 32 : ThreadGuides.avatar
    }

    /// "나 · 메모 · 3일 전" — 누가, 어떤 뜻으로, 언제.
    private var byline: String {
        var parts = [authorName]
        // 출처가 곧 이름인 자료만 '자료' 를 덧붙인다 (이름이 '자료' 면 되풀이하지 않는다)
        if !entry.isReference || entry.source != nil { parts.append(entry.symbolKind.label) }
        parts.append(entry.createdAt.postAge)
        return parts.joined(separator: " · ")
    }

    var body: some View {
        PostRow(connectsDown: connectsDown, avatarSize: avatarSize, gap: 14) {
            ThoughtSymbol(kind: entry.symbolKind, size: avatarSize)
                .accessibilityHidden(true)
        } content: {
            VStack(alignment: .leading, spacing: 8) {
                // 줄을 누르면 이 줄에서 할 수 있는 일이 나온다 — 답글 · 정리 단계 · 수정 · 복사 · 삭제
                Menu {
                    actions
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(byline)
                            .font(.caption)
                            .foregroundStyle(Color.subInk)
                        // 사진만 올린 글이면 글 줄은 없다
                        if !entry.content.isEmpty {
                            Text(entry.content)
                                .font(.body)
                                .fontWeight(entry.symbolKind == .core ? .semibold : .regular)
                                .foregroundStyle(entry.isReference ? Color.subInk : Color.ink)
                                .lineSpacing(5)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .accessibilityLabel(Text(verbatim: "\(byline): \(entry.content)"))
                .accessibilityValue(replyCount > 0 ? String(localized: "\(replyCount)개 생각") : "")
                // 맥에서는 오른쪽 클릭으로도
                .contextMenu { actions }

                if !entry.photos.isEmpty {
                    PostPhotos(names: entry.photos)
                }
            }
        }
        .padding(.leading, CGFloat(depth) * ThreadGuides.step)
        .background(alignment: .topLeading) {
            if depth > 0 {
                ThreadGuides(depth: depth, guides: guides)
                    .stroke(Color.ink.opacity(0.14), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .accessibilityHidden(true)
            }
        }
    }

    // MARK: - 이 줄에서 할 수 있는 일

    @ViewBuilder
    private var actions: some View {
        Button {
            onReply?()
        } label: {
            Label("이어서 생각하기", systemImage: "arrow.turn.down.right")
        }
        if !entry.isReference {
            Menu {
                ForEach(Self.layerNames.indices, id: \.self) { lvl in
                    Button {
                        onLayerChange?(lvl)
                        Announce.say(String(localized: "\(Self.layerNames[lvl]) 단계로 변경됨"))
                    } label: {
                        if entry.layer == lvl {
                            Label("\(Self.layerNames[lvl]) · \(Self.layerHints[lvl])", systemImage: "checkmark")
                        } else {
                            Text("\(Self.layerNames[lvl]) · \(Self.layerHints[lvl])")
                        }
                    }
                }
            } label: {
                Label("정리 단계", systemImage: "square.stack.3d.up")
            }
        }
        Button {
            onEdit?()
        } label: {
            Label("수정", systemImage: "pencil")
        }
        Button {
            Clipboard.copy(entry.content)
            Announce.say(String(localized: "복사되었습니다"))
        } label: {
            Label("복사", systemImage: "doc.on.doc")
        }
        Divider()
        Button(role: .destructive) {
            onDelete?()
        } label: {
            Label("삭제", systemImage: "trash")
        }
    }
}

// MARK: - 엔트리 수정 시트

struct EntryEditSheet: View {

    @Environment(\.dismiss) private var dismiss

    let entry: ThoughtEntry
    var onSave: (String, [String]) -> Void

    @State private var text: String
    @State private var photos: [String]
    @FocusState private var isFocused: Bool

    init(entry: ThoughtEntry, onSave: @escaping (String, [String]) -> Void) {
        self.entry = entry
        self.onSave = onSave
        _text = State(initialValue: entry.content)
        _photos = State(initialValue: entry.photos)
    }

    private var hasContent: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !photos.isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    TextEditor(text: $text)
                        .focused($isFocused)
                        .frame(minHeight: 220)
                        .scrollContentBackground(.hidden)
                        .font(.body)
                        .lineSpacing(4)
                    if !photos.isEmpty {
                        PostPhotos(names: photos, height: 110) { name in photos.removeAll { $0 == name } }
                    }
                    // 자료는 글로만 붙인다
                    if !entry.isReference {
                        PhotoPickerButton(photos: $photos)
                    }
                }
                .padding(.horizontal, PostMetrics.side)
                .padding(.vertical, 8)
            }
            .navigationTitle("생각 수정")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .barLeading) {
                    Button("취소", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .barConfirm) {
                    Button("저장", systemImage: "checkmark") {
                        onSave(text, photos)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(!hasContent)
                }
            }
            .onAppear { isFocused = true }
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        EntryRowView(entry: ThoughtEntry(content: "날것의 생각. 아직 정리되지 않은 상태.", layer: 0), connectsDown: true)
        EntryRowView(entry: ThoughtEntry(content: "핵심 인사이트: 보상 지연 시간의 격차가 깊은 사고를 방해한다", layer: 2), connectsDown: true)
        EntryRowView(entry: ThoughtEntry(content: "도파민 보상의 즉시성이 클수록 만족 지연 능력이 약해진다. 숏폼은 가변 보상 스케줄로 이 회로를 강하게 자극한다.", kind: .reference, source: "Claude"), connectsDown: true)
        EntryRowView(entry: ThoughtEntry(content: "최종 요약: 외부 앵커와 진입 비용 최소화가 필수", layer: 3))
    }
    .padding()
}
