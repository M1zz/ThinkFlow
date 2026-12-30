import SwiftUI
import LeeoKit

struct ThreadDetailView: View {
    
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
    @Environment(\.dynamicTypeSize) private var typeSize
    /// 새 디자인 미리 써 보기. 꺼져 있으면 지금 화면(LegacyScreens.swift)을 그린다.
    @AppStorage(LeeoPreview.key("design.new")) private var newDesign = false
    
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
        for entry in trunk {
            visit(entry, depth: 0, guides: [], trunkContinues: false)
        }
        return result
    }

    var body: some View {
        if newDesign {
            newBody
        } else {
            LegacyThreadDetailView(thread: thread)
        }
    }

    private var newBody: some View {
        let sorted = sortedEntries
        let rows = nodes

        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {

                // 아주 큰 글자에서는 고정하지 않고 글과 함께 흐르게 한다 (고정하면 글 읽을 자리가 없다)
                if typeSize.isAccessibilitySize {
                    bridgeCard(lineLimit: nil)
                        .padding(.bottom, 12)
                }

                Text(currentThread.metaLine)
                    .font(.body)
                    .foregroundStyle(Color.subInk)
                    .padding(.bottom, 12)

                if sorted.isEmpty {
                    emptyEntries
                } else {
                    ForEach(rows) { node in
                        let entry = node.entry
                        if node.depth == 0, node.id != rows.first?.id {
                            Divider().overlay(Color.chip).padding(.bottom, 14)
                        }
                        EntryRowView(
                            entry: entry,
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
        .safeAreaInset(edge: .top, spacing: 0) {
            // 끊어둔 문장은 언제나 맨 위에서 기다린다
            if !typeSize.isAccessibilitySize {
                bridgeCard(lineLimit: 4)
                    .padding(.horizontal, PostMetrics.side)
                    .padding(.vertical, 8)
                    .background(Color.appBackground)
            }
        }
        .safeAreaInset(edge: .bottom) {
            actionBar
        }
        .sheet(isPresented: $showContinueSheet) {
            ContinueThinkingSheet(thread: currentThread)
        }
        .sheet(item: $replyTarget) { entry in
            ContinueThinkingSheet(thread: currentThread, replyTo: entry)
        }
        .sheet(isPresented: $showBridgeEditor) {
            BridgeEditorView(thread: currentThread)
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

    // MARK: - 끊어둔 문장 (누르면 그 문장에서 이어 쓴다. 없으면 보이지 않는다)

    @ViewBuilder
    private func bridgeCard(lineLimit: Int?) -> some View {
        let question = currentThread.bridge.nextQuestion
        if !question.isEmpty {
            Button {
                showContinueSheet = true
            } label: {
                BridgeCard(text: question, lineLimit: lineLimit)
            }
            .buttonStyle(.plain)
            .accessibilityHint(String(localized: "이어서 생각하기"))
        }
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

    // MARK: - 아래 단추 둘: 이어서 생각하기 · 여기서 끊어두기

    private var actionBar: some View {
        VStack(spacing: 8) {
            Button("이어서 생각하기") { showContinueSheet = true }
                .buttonStyle(PrimaryButtonStyle())
            Button {
                showBridgeEditor = true
            } label: {
                Text("여기서 끊어두기", comment: "Button and screen title: leave a sentence to pick up from next time")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(QuietButtonStyle())
        }
        .padding(.horizontal, PostMetrics.side)
        .padding(.vertical, 8)
        .background(Color.appBackground)
    }
}

#Preview {
    NavigationStack {
        ThreadDetailView(thread: ThoughtThread.sampleThreads[0])
            .environment(ThoughtStore())
    }
}
