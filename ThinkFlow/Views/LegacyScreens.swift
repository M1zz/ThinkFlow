//
//  LegacyScreens.swift
//  ThinkFlow
//
//  ⚠️ 새 디자인을 모두에게 내는 배포에서 이 파일을 지운다.
//
//  설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 미리 써 보기(`design.new`)를 켜지 않은 사람이 보는 지금 화면 짜임이다.
//  홈의 피드 글, 생각 한 줄기, 생각 한 줄, 끊어둔 문장 적기. 색과 심볼은 새 것을 쓴다.
//  부르는 곳: HomeView(피드) · ThreadDetailView · BridgeEditorView 의 body 맨 앞.
//

import SwiftUI
import LeeoKit

// MARK: - 끊어둔 문장 줄 · 검은 알약 단추 · 피드의 글 하나

/// 끊어둔 문장 — 스레드 끝에 놓인 쓰다 만 글. 누르면 이 문장에서 이어 쓴다.
struct LegacyBridgePost: View {
    var title: LocalizedStringKey = "끊어둔 문장"
    let text: String
    var connectsDown = false
    /// 다시 들어올 때 가장 먼저 읽혀야 하는 자리에서는 크게.
    var prominent = false

    var body: some View {
        PostRow(connectsDown: connectsDown, avatarSize: PostMetrics.smallAvatar) {
            PostAvatar(kind: .bridge, size: PostMetrics.smallAvatar)
        } content: {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.bridgeText)
                Text(text)
                    .font(prominent ? .title3 : .body)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.ink)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("끊어둔 문장: \(text)")
    }
}

extension View {
    /// 화면에서 가장 중요한 단추 하나 — 검은 알약 (어두운 화면에서는 흰 알약).
    func legacyPostButtonStyle(enabled: Bool = true) -> some View {
        self
            .fontWeight(.semibold)
            .foregroundStyle(Color.appBackground)
            .padding(.horizontal, 20)
            .padding(.vertical, 13)
            .background(Color.ink.opacity(enabled ? 1 : 0.25), in: Capsule())
    }
}

// MARK: - 피드의 글 하나 (스레드 하나)

/// 첫 생각 → 핵심 · 직전 생각 → 끊어둔 문장이 한 줄로 이어진 작은 스레드.
struct LegacyThreadCardView: View {

    let thread: ThoughtThread
    var onContinue: (() -> Void)?

    private var root: ThoughtEntry? { thread.firstEntry }
    private var followUps: [ThoughtEntry] {
        thread.recapEntries.filter { $0.id != root?.id }
    }
    private var hasBridge: Bool { !thread.bridge.nextQuestion.isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            PostRow(connectsDown: !followUps.isEmpty || hasBridge) {
                PostAvatar(kind: .thought(thread.emoji))
            } content: {
                VStack(alignment: .leading, spacing: 4) {
                    PostAuthor(date: thread.lastWrittenAt)
                    Text(root?.content ?? thread.displayTitle)
                        .font(.body)
                        .foregroundStyle(Color.ink)
                        .lineSpacing(3)
                        .lineLimit(6)
                        .multilineTextAlignment(.leading)
                    if let photos = root?.photos, !photos.isEmpty {
                        PostPhotos(names: photos, height: 170)
                            .padding(.top, 4)
                    }
                    actions
                        .padding(.top, 6)
                }
            }

            ForEach(followUps) { entry in
                PostRow(connectsDown: hasBridge || entry.id != followUps.last?.id,
                        avatarSize: PostMetrics.smallAvatar) {
                    PostAvatar(kind: .thought(thread.emoji), size: PostMetrics.smallAvatar)
                } content: {
                    followUp(entry)
                }
            }

            if hasBridge {
                if let onContinue {
                    Button(action: onContinue) {
                        LegacyBridgePost(text: thread.bridge.nextQuestion)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("\(thread.displayTitle)에 생각을 이어 적습니다")
                } else {
                    LegacyBridgePost(text: thread.bridge.nextQuestion)
                }
            }
        }
        .padding(.horizontal, PostMetrics.side)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }

    /// 핵심으로 추린 생각이나 직전 생각 — 다시 들어올 때 맥락을 되살린다.
    private func followUp(_ entry: ThoughtEntry) -> some View {
        let isLast = entry.id == thread.lastEntry?.id
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if entry.layer > 0 { LayerBadge(entry: entry) }
                if isLast {
                    Text("직전 생각")
                        .font(.body.weight(.medium))
                        .foregroundStyle(Color.subInk)
                }
            }
            if !entry.content.isEmpty {
                Text(entry.content)
                    .font(.body)
                    .foregroundStyle(entry.layer >= 2 ? Color.ink : Color.subInk)
                    .lineSpacing(3)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }
            if !entry.photos.isEmpty {
                PostPhotos(names: entry.photos, height: 80)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(isLast ? String(localized: "직전 생각") : entry.layerLabel): \(entry.content)")
    }

    /// 첫 생각에 이어 적은 생각의 수 — 첫 생각 자신은 세지 않는다.
    private var replies: Int { max(thread.entryCount - 1, 0) }

    /// 말풍선. 이어 적은 생각이 없으면 숫자 없이 단추만.
    private var replyLabel: some View {
        HStack(spacing: 5) {
            Image(systemName: "bubble.left")
            if replies > 0 {
                Text("\(replies)")
                    .leeoRolling(replies)
            }
        }
    }

    /// 글 아래 한 줄 — 답글(이어 적은 생각) · 공유 · 붙인 자료 · 쌓인 생각 시간.
    private var actions: some View {
        HStack(spacing: 18) {
            if let onContinue {
                Button(action: onContinue) {
                    replyLabel
                        .frame(minWidth: 28, minHeight: 28, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("이어서 생각하기")
                .accessibilityValue(replies > 0 ? String(localized: "\(replies)개 생각") : "")
                .accessibilityHint("\(thread.displayTitle)에 생각을 이어 적습니다")
            } else {
                replyLabel
                    .accessibilityLabel("\(replies)개 생각")
            }
            ThreadShareButton(thread: thread)
                .buttonStyle(.plain)
            if thread.referenceCount > 0 {
                Label("\(thread.referenceCount)", systemImage: "paperclip")
                    .accessibilityLabel(Text("자료") + Text(verbatim: " \(thread.referenceCount)"))
            }
            if thread.totalThinkingSeconds >= 60 {
                Label(thread.formattedThinkingTime, systemImage: "clock")
                    .accessibilityLabel("누적 \(thread.formattedThinkingTime)")
            }
        }
        .font(.body)
        .foregroundStyle(Color.subInk)
    }
}

// MARK: - 생각 한 줄 (글 아래 단추 줄)

struct LegacyEntryRowView: View {

    let entry: ThoughtEntry
    /// 이 글이 속한 스레드의 이모지 — 내 생각의 얼굴로 쓴다.
    var emoji: String = "💭"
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

    @State private var copied = false

    /// 내 생각은 '나', 붙여 둔 자료는 그 출처가 글쓴이다 — 내 스레드에 달린 남의 답글처럼 읽힌다.
    private var authorName: String {
        entry.isReference ? (entry.source ?? String(localized: "자료")) : String(localized: "나")
    }

    private var avatarSize: CGFloat {
        depth == 0 ? PostMetrics.avatar : ThreadGuides.avatar
    }

    var body: some View {
        PostRow(connectsDown: connectsDown, avatarSize: avatarSize, gap: 16) {
            PostAvatar(kind: entry.isReference ? .reference : .thought(emoji), size: avatarSize)
        } content: {
            VStack(alignment: .leading, spacing: 6) {

                // 글쓴이 줄 — 이름 · 정리 단계(자료는 자료 표시) · 올린 때
                HStack(spacing: 6) {
                    PostAuthor(name: authorName)
                    // 기본 단계(메모)는 딱지를 붙이지 않는다 — 그냥 이어지는 생각이다
                    if !entry.isReference {
                        if entry.layer > 0 { LayerBadge(entry: entry) }
                    } else if entry.source != nil {
                        referenceBadge
                    }
                    Text(entry.createdAt.postAge)
                        .font(.body)
                        .foregroundStyle(Color.subInk)
                        .lineLimit(1)
                        .accessibilityLabel(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                    Spacer(minLength: 0)
                }

                // 내용 — 사진만 올린 글이면 글 줄은 없다
                if !entry.content.isEmpty {
                    Text(entry.content)
                        .font(.body)
                        .foregroundStyle(entry.isReference ? Color.subInk : Color.ink)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !entry.photos.isEmpty {
                    PostPhotos(names: entry.photos)
                }

                // 글 아래 한 줄 — 답글 · 정리 단계 · 수정 · 복사
                HStack(spacing: 22) {
                    Button {
                        onReply?()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "bubble.left")
                            if replyCount > 0 {
                                Text("\(replyCount)")
                                    .leeoRolling(replyCount)
                            }
                        }
                        .frame(minWidth: 28, minHeight: 28, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel("이어서 생각하기")
                    .accessibilityValue(replyCount > 0 ? String(localized: "\(replyCount)개 생각") : "")

                    if !entry.isReference {
                        layerMenu {
                            Image(systemName: "square.stack.3d.up")
                                .frame(minWidth: 28, minHeight: 28, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                    }

                    Button {
                        onEdit?()
                    } label: {
                        Image(systemName: "pencil")
                            .frame(minWidth: 28, minHeight: 28, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("수정")

                    Button {
                        Clipboard.copy(entry.content)
                        Announce.say(String(localized: "복사되었습니다"))
                        withAnimation(.spring(duration: 0.2)) { copied = true }
                        Task {
                            try? await Task.sleep(for: .seconds(1.5))
                            withAnimation { copied = false }
                        }
                    } label: {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .foregroundStyle(copied ? Color.ink : Color.subInk)
                            .contentTransition(.symbolEffect(.replace))
                            .frame(minWidth: 28, minHeight: 28, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("복사")
                    .accessibilityHint(entry.isReference ? String(localized: "이 자료를 클립보드에 복사합니다") : String(localized: "이 생각을 클립보드에 복사합니다"))
                }
                .buttonStyle(.plain)
                .font(.body)
                .foregroundStyle(Color.subInk)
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
        .contentShape(Rectangle())
        .contextMenu {
            Button {
                onEdit?()
            } label: {
                Label("수정", systemImage: "pencil")
            }
            Button {
                Clipboard.copy(entry.content)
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

    // MARK: - 정리 단계 메뉴

    /// 정리 단계를 고르는 메뉴. 글 아래 아이콘이 연다 — 이름 옆 딱지는 표시만 한다.
    private func layerMenu<L: View>(@ViewBuilder label: () -> L) -> some View {
        Menu {
            Text("정리 단계")
            ForEach(EntryRowView.layerNames.indices, id: \.self) { lvl in
                Button {
                    onLayerChange?(lvl)
                    Announce.say(String(localized: "\(EntryRowView.layerNames[lvl]) 단계로 변경됨")
                    )
                } label: {
                    if entry.layer == lvl {
                        Label("\(EntryRowView.layerNames[lvl]) · \(EntryRowView.layerHints[lvl])", systemImage: "checkmark")
                    } else {
                        Text("\(EntryRowView.layerNames[lvl]) · \(EntryRowView.layerHints[lvl])")
                    }
                }
            }
        } label: {
            label()
        }
        .accessibilityLabel("정리 단계, 현재 \(entry.layerLabel)")
        .accessibilityHint("두 번 탭하면 단계를 바꿉니다")
    }

    // MARK: - 자료 출처 배지 (조사 결과)

    private var referenceBadge: some View {
        HStack(spacing: 5) {
            ThoughtSymbol(kind: .reference, size: 18)
                .accessibilityHidden(true)
            Text("자료")
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.subInk)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(entry.source.map { String(localized: "조사 자료, 출처 \($0)") } ?? String(localized: "조사 자료"))
    }
}

// MARK: - 생각 한 줄기

struct LegacyThreadDetailView: View {
    
    @Environment(ThoughtStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    
    let thread: ThoughtThread
    
    @State private var showContinueSheet = false
    @State private var showBridgeEditor = false
    @State private var showDeleteAlert = false
    @State private var sortNewestFirst = false
    @State private var editingEntry: ThoughtEntry?
    /// 답글을 달 글. 큰 줄기에 이어 쓸 때는 쓰지 않는다(showContinueSheet).
    @State private var replyTarget: ThoughtEntry?
    
    private var currentThread: ThoughtThread {
        store.threads.first { $0.id == thread.id } ?? thread
    }
    
    private var sortedEntries: [ThoughtEntry] {
        currentThread.entries.sorted {
            sortNewestFirst ? $0.createdAt > $1.createdAt : $0.createdAt < $1.createdAt
        }
    }

    /// 화면에 그릴 한 줄 — 글과, 그 글이 답글 나무의 어디에 있는지.
    private struct Node: Identifiable {
        let entry: ThoughtEntry
        let depth: Int
        let guides: [Bool]
        let connectsDown: Bool
        let replyCount: Int
        var id: UUID { entry.id }
    }

    /// 들여 쓰는 깊이의 한도. 더 깊은 답글은 같은 칸에 이어 붙인다 (좁은 화면에서 글 폭을 지킨다).
    private static let maxDepth = 3

    /// 큰 줄기의 글을 고른 순서대로 놓고, 글마다 그 답글을 쓴 순서대로 바로 아래에 붙인다.
    /// 답글은 큰 줄기의 순서를 뒤집어도 언제나 답한 글 아래에 선다 — 위계가 깨지지 않는다.
    private var nodes: [Node] {
        let entries = currentThread.entries
        let ids = Set(entries.map(\.id))
        let chronological = entries.sorted { $0.createdAt < $1.createdAt }
        // 답한 글이 지워져 없으면 큰 줄기로 본다
        let replies = Dictionary(grouping: chronological.filter { $0.parentID.map(ids.contains) ?? false },
                                 by: { $0.parentID! })
        let trunk = sortedEntries.filter { !($0.parentID.map(ids.contains) ?? false) }

        var result: [Node] = []
        func visit(_ entry: ThoughtEntry, depth: Int, guides: [Bool], trunkContinues: Bool) {
            let children = replies[entry.id] ?? []
            result.append(Node(
                entry: entry,
                depth: depth,
                guides: guides,
                connectsDown: !children.isEmpty || (depth == 0 && trunkContinues),
                replyCount: children.count
            ))
            for (index, child) in children.enumerated() {
                let hasNextSibling = index < children.count - 1
                if depth < Self.maxDepth {
                    // 맨 왼쪽 칸은 큰 줄기의 선도 함께 지난다
                    let continues = hasNextSibling || (depth == 0 && trunkContinues)
                    visit(child, depth: depth + 1, guides: guides + [continues], trunkContinues: trunkContinues)
                } else {
                    visit(child, depth: depth, guides: guides, trunkContinues: trunkContinues)
                }
            }
        }
        for (index, entry) in trunk.enumerated() {
            // 오래된순이면 마지막 글 아래에 끊어둔 문장이 이어진다
            visit(entry, depth: 0, guides: [], trunkContinues: index < trunk.count - 1 || !sortNewestFirst)
        }
        return result
    }

    var body: some View {
        let sorted = sortedEntries

        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {

                Text(currentThread.metaLine)
                    .font(.body)
                    .foregroundStyle(Color.subInk)
                    .padding(.bottom, 16)

                // 끊어둔 문장은 스레드의 가장 새 글 자리에 선다 — 최신순이면 맨 위, 오래된순이면 맨 아래.
                if sortNewestFirst {
                    bridgeRow(connectsDown: !sorted.isEmpty)
                }

                if sorted.isEmpty {
                    emptyEntries
                } else {
                    ForEach(nodes) { node in
                        let entry = node.entry
                        LegacyEntryRowView(
                            entry: entry,
                            emoji: currentThread.emoji,
                            connectsDown: node.connectsDown,
                            depth: node.depth,
                            guides: node.guides,
                            replyCount: node.replyCount,
                            onReply: { replyTarget = entry },
                            onLayerChange: { newLayer in
                                store.updateEntryLayer(
                                    threadID: currentThread.id,
                                    entryID: entry.id,
                                    newLayer: newLayer
                                )
                            },
                            onEdit: {
                                editingEntry = entry
                            },
                            onDelete: {
                                store.deleteEntry(threadID: currentThread.id, entryID: entry.id)
                            }
                        )
                        // 초점 이동: 고치거나 답글을 다는 글만 선명하게 남긴다
                        .leeoFocus(entry.id == (editingEntry ?? replyTarget)?.id,
                                   active: editingEntry != nil || replyTarget != nil)
                    }
                }

                if !sortNewestFirst {
                    bridgeRow(connectsDown: false)
                }
            }
            .padding(.horizontal, PostMetrics.side)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .background(Color.appBackground)
        .navigationTitle("\(currentThread.emoji) \(currentThread.displayTitle)")
        .inlineNavigationTitle()
        .toolbar {
            ToolbarItem(placement: .barTrailing) {
                ThreadShareButton(thread: currentThread)
            }
            ToolbarItem(placement: .barTrailing) {
                Menu {
                    // 비어 있을 때는 본문의 끊어둔 문장 줄이 같은 창을 연다.
                    if !currentThread.bridge.nextQuestion.isEmpty {
                        Button {
                            showBridgeEditor = true
                        } label: {
                            Label("끊어둔 문장 수정", systemImage: "bookmark")
                        }
                    }

                    if !sorted.isEmpty {
                        Button {
                            Clipboard.copy(sorted
                                .map { "[\($0.layerLabel)] \($0.content)" }
                                .joined(separator: "\n\n"))
                            Announce.say(String(localized: "복사되었습니다"))
                        } label: {
                            Label("전체 복사", systemImage: "doc.on.doc")
                        }

                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                sortNewestFirst.toggle()
                            }
                        } label: {
                            Label(sortNewestFirst ? String(localized: "최신순") : String(localized: "오래된순"),
                                  systemImage: sortNewestFirst ? "arrow.down" : "arrow.up")
                        }
                    }

                    TopThreadButton(thread: currentThread)

                    Divider()

                    Button(role: .destructive) {
                        showDeleteAlert = true
                    } label: {
                        Label("삭제", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel("더 보기")
            }
        }
        .safeAreaInset(edge: .bottom) {
            replyBar
        }
        .sheet(isPresented: $showContinueSheet) {
            ContinueThinkingSheet(thread: currentThread)
        }
        .sheet(item: $replyTarget) { entry in
            ContinueThinkingSheet(thread: currentThread, replyTo: entry)
        }
        .sheet(isPresented: $showBridgeEditor) {
            LegacyBridgeEditorView(thread: currentThread)
        }
        .sheet(item: $editingEntry) { entry in
            EntryEditSheet(entry: entry) { newContent, newPhotos in
                store.updateEntryContent(
                    threadID: currentThread.id,
                    entryID: entry.id,
                    content: newContent,
                    photos: newPhotos
                )
            }
        }
        .alert("이 생각을 삭제할까요?", isPresented: $showDeleteAlert) {
            Button("삭제", role: .destructive) {
                store.deleteThread(id: thread.id)
                dismiss()
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("'\(currentThread.displayTitle)' 스레드의 모든 메모와 브릿지가 삭제됩니다.")
        }
        .onAppear {
            store.startSession(threadID: thread.id)
        }
        .onDisappear {
            store.endSession()
        }
    }

    // MARK: - 끊어둔 문장 (누르면 그 문장에서 이어 쓴다. 비어 있으면 적어 둔다)

    private func bridgeRow(connectsDown: Bool) -> some View {
        let question = currentThread.bridge.nextQuestion
        return Button {
            if question.isEmpty {
                showBridgeEditor = true
            } else {
                showContinueSheet = true
            }
        } label: {
            if question.isEmpty {
                PostRow(connectsDown: connectsDown, avatarSize: PostMetrics.smallAvatar) {
                    PostAvatar(kind: .bridge, size: PostMetrics.smallAvatar)
                } content: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("끊어둔 문장")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.bridgeText)
                        Text("기세가 있을 때 문장을 끊어두세요.\n다음에 열면 뇌가 자동으로 이어받습니다.")
                            .font(.body)
                            .foregroundStyle(Color.subInk)
                            .lineSpacing(3)
                            .multilineTextAlignment(.leading)
                    }
                }
            } else {
                LegacyBridgePost(text: question, connectsDown: connectsDown, prominent: true)
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint(question.isEmpty ? String(localized: "끊어둔 문장 수정") : String(localized: "이어서 생각하기"))
    }

    // MARK: - 아직 적은 것이 없을 때

    private var emptyEntries: some View {
        VStack(spacing: 8) {
            Image(systemName: "text.bubble")
                .font(.largeTitle)
                .foregroundStyle(Color.subInk)
                .accessibilityHidden(true)
            Text("아직 기록이 없어요")
                .font(.body)
                .foregroundStyle(Color.subInk)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - 답글 막대 (이어서 생각하기)

    private var replyBar: some View {
        Button {
            showContinueSheet = true
        } label: {
            HStack(spacing: 10) {
                PostAvatar(kind: .thought(currentThread.emoji), size: 26)
                Text("이어서 생각하기")
                    .font(.body)
                    .foregroundStyle(Color.subInk)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.raisedBackground, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, PostMetrics.side)
        .padding(.vertical, 8)
        .background(Color.appBackground)
    }
}

// MARK: - 끊어둔 문장 적기

struct LegacyBridgeEditorView: View {

    @Environment(ThoughtStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let thread: ThoughtThread

    @State private var nextStartingPoint = ""
    @FocusState private var isFocused: Bool

    private var hasContent: Bool {
        !nextStartingPoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        TextEditor(text: $nextStartingPoint)
                            .focused($isFocused)
                            .accessibilityLabel("끊어둔 문장")
                            .frame(minHeight: 160)
                            .scrollContentBackground(.hidden)
                            .font(.body)
                            .lineSpacing(4)

                        if nextStartingPoint.isEmpty {
                            Text("예: \"숏폼이 뇌를 망치는 이유는 보상 주기 때문인데, 그렇다면…\"")
                                .font(.body)
                                .foregroundStyle(Color.subInk)
                        }
                    }
                    .padding(16)
                    .background(Color.bridgeSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.bridge.opacity(hasContent ? 1 : 0.35), lineWidth: 1.5)
                    )

                    Spacer(minLength: 80)
                }
                .padding(.horizontal, PostMetrics.side)
                .padding(.vertical, 16)
            }
            .background(Color.appBackground)
            .navigationTitle("끊어둔 문장")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .barLeading) {
                    Button("취소", systemImage: "xmark") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    store.updateBridge(
                        for: thread.id,
                        nextQuestion: nextStartingPoint.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                    dismiss()
                } label: {
                    Text("저장")
                        .frame(maxWidth: .infinity)
                        .legacyPostButtonStyle(enabled: hasContent)
                        .padding(.horizontal, PostMetrics.side)
                        .padding(.vertical, 8)
                }
                .disabled(!hasContent)
                .background(Color.appBackground)
            }
            .onAppear {
                nextStartingPoint = thread.bridge.nextQuestion
                isFocused = true
            }
        }
    }
}
