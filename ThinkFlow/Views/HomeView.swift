import SwiftUI
import LeeoKit

struct HomeView: View {
    
    @Environment(ThoughtStore.self) private var store
    @State private var showBrainDump = false
    /// 다른 앱(밑줄 · 질문노트)이 넘겨 준 출발 문장. 새 생각 화면에 채워서 열 뿐, 저장은 사용자가 한다.
    @State private var handoffSeed: HandoffSeed?
    @State private var selectedThread: ThoughtThread?
    @State private var continueThread: ThoughtThread?
    @State private var exportFile: ExportFile?
    @State private var showSupport = false
    /// 설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 미리 써 보기. 꺼져 있으면 지금 홈(피드)을 그린다.
    @AppStorage(LeeoPreview.key("design.new")) private var newDesign = false
    /// 아직 줄기가 되지 않은 메모 목록.
    @State private var showDumpList = false
    @State private var sharePayload: ThreadSharePayload?
    @Environment(\.dynamicTypeSize) private var typeSize
    /// 무료 한도 · 잠긴 위젯에 부딪혔을 때 띄우는 페이월.
    @State private var paywallReason: PaywallReason?
    /// 구독 중인 사람에게 6개월째 · 갱신 7일 전에 한 번씩 서는 '구독 졸업' 평생가.
    @State private var showGraduation = false
    private var pro: ProStore { .shared }
    /// 접혀 있을 때 밀어 넣은 스레드 화면들.
    @State private var path: [ThoughtThread.ID] = []
    /// 아이폰 듀오를 폈을 때 결과 쪽 판에 펼쳐 둔 스레드. 없으면 가장 최근 스레드.
    @State private var shownThreadID: ThoughtThread.ID?
    /// 처음 연 사람에게 한 번 보여 주는 안내 (→ OnboardingView). 데이터가 있으면 본 것으로 친다.
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @State private var showOnboarding = false
    /// 안내 끝에서 "첫 생각 꺼내기" 를 눌렀다 — 안내가 닫히면 새 생각 화면을 연다.
    @State private var startAfterOnboarding = false
    @Environment(\.foldLayout) private var fold
    @Environment(\.horizontalSizeClass) private var sizeClass
    #if DEBUG
    @State private var screenshotThreadID: UUID?
    #endif

    struct HandoffSeed: Identifiable {
        let id = UUID()
        let text: String
    }

    struct ExportFile: Identifiable {
        let id = UUID()
        let url: URL
    }
    
    var body: some View {
        // 아이폰 듀오를 펴면 고르는 쪽(왼쪽 · 아래)에 이 목록, 결과 쪽(오른쪽 · 위)에 고른 스레드.
        // 접혀 있거나 보통 아이폰이면 목록만 그린다 — 지금 화면 그대로.
        Group {
            if isWidePad {
                // 넓은 아이패드: 접힌 선 없이 왼쪽 목록 | 오른쪽 고른 스레드.
                HStack(spacing: 0) {
                    home.frame(width: 400)
                    Divider().ignoresSafeArea()
                    FoldThreadPane(thread: shownThread)
                }
            } else {
                FoldSplitView {
                    home
                } result: {
                    FoldThreadPane(thread: shownThread)
                }
            }
        }
        .onChange(of: split) { _, unfolded in
            // 접힌 채 보던 스레드가 있으면 펴는 순간 결과 쪽으로 옮긴다.
            guard unfolded, let last = path.last else { return }
            shownThreadID = last
            path.removeAll()
        }
    }

    /// 넓은 아이패드 · 맥 창인가. Slide Over · 좁은 분할에서는 아이폰처럼 밀어 넣는다.
    private var isWidePad: Bool {
        #if os(macOS)
        true
        #elseif os(iOS)
        UIDevice.current.userInterfaceIdiom == .pad && sizeClass == .regular
        #else
        false
        #endif
    }
    /// 두 칸으로 서는가: 펼친 듀오이거나 넓은 아이패드.
    private var split: Bool { fold.isUnfolded || isWidePad }

    private var shownThread: ThoughtThread? {
        store.threads.first { $0.id == shownThreadID } ?? store.mostRecentThread
    }

    /// 접혀 있으면 스레드 화면을 밀어 넣고, 펴져 있으면 결과 쪽 판에 펼친다.
    private func open(_ thread: ThoughtThread) {
        if split {
            shownThreadID = thread.id
        } else {
            path.append(thread.id)
        }
    }

    private var home: some View {
        NavigationStack(path: $path) {
            ScrollView {
                if newDesign {
                    newFeed
                } else {
                    legacyFeed
                }
            }
            // 피사계 심도: 창이 뜬 동안 목록이 뒤로 물러난다
            .leeoDepth(isBehindSheet)
            .background(Color.appBackground)
            .safeAreaInset(edge: .bottom) {
                if newDesign {
                    composerBar
                }
            }
            // 홈에는 앱 이름을 적지 않는다 — 제목 없이 작은 제목 줄만 둔다
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .barTrailing) {
                    exportMenu
                }
                ToolbarItem(placement: .barTrailing) {
                    #if os(macOS)
                    SettingsLink {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("설정")
                    #else
                    Button {
                        showSupport = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("설정")
                    .accessibilityHint("지원 및 앱 정보를 엽니다")
                    #endif
                }
            }
            .sheet(isPresented: $showBrainDump) {
                BrainDumpSheet()
            }
            .sheet(isPresented: $showDumpList) {
                DumpListSheet()
            }
            .shareSheet(item: $sharePayload) { $0.items }
            .sheet(item: $handoffSeed) { seed in
                BrainDumpSheet(seed: seed.text)
            }
            .sheet(item: $continueThread, onDismiss: offerProAfterContinuing) { thread in
                ContinueThinkingSheet(thread: thread)
            }
            .exportFile(item: $exportFile) { $0.url }
            .sheet(isPresented: $showSupport) {
                ThinkFlowSupportView()
            }
            .sheet(item: $paywallReason) { reason in
                ProPaywallView(reason: reason)
            }
            .sheet(isPresented: $showGraduation) {
                ProGraduationSheet()
            }
            .navigationDestination(for: ThoughtThread.ID.self) { threadID in
                if let thread = store.threads.first(where: { $0.id == threadID }) {
                    ThreadDetailView(thread: thread)
                }
            }
            #if DEBUG
            .navigationDestination(item: $screenshotThreadID) { threadID in
                if let thread = store.threads.first(where: { $0.id == threadID }) {
                    ThreadDetailView(thread: thread)
                }
            }
            #endif
        }
        .onOpenURL { url in
            handleDeepLink(url)
        }
        .focusedSceneValue(\.newThought) { showBrainDump = true }
        .onboardingCover(isPresented: $showOnboarding, onDismiss: {
            if startAfterOnboarding {
                startAfterOnboarding = false
                showBrainDump = true
            }
        }) {
            OnboardingView { startFirst in
                hasSeenOnboarding = true
                startAfterOnboarding = startFirst
                showOnboarding = false
            }
        }
        .onAppear { decideOnboarding() }
        // 안내가 떠 있는 동안 생각이 들어오면(Siri · 복원) 이미 쓰는 사람이다 — 닫는다.
        .onChange(of: hasData) { _, has in
            guard has, showOnboarding, !Self.forcesOnboarding else { return }
            hasSeenOnboarding = true
            showOnboarding = false
        }
        // Siri · Spotlight 에서 고른 생각을 연다 (→ OpenThoughtIntent).
        .onChange(of: store.openRequestID, initial: true) { _, id in
            guard let id else { return }
            store.openRequestID = nil
            guard let thread = store.threads.first(where: { $0.id == id }) else { return }
            showBrainDump = false
            continueThread = nil
            open(thread)
        }
        // 구독 졸업은 다른 창이 떠 있지 않을 때만. 떠 있으면 다음에 열 때로 미룬다.
        .onChange(of: pro.graduationIsDue, initial: true) { _, due in
            guard due, !isPresentingSheet else { return }
            pro.markGraduationOffered()
            showGraduation = true
        }
        #if DEBUG
        .onAppear { openScreenshotScene() }
        #endif
    }

    private var hasData: Bool { !store.threads.isEmpty || !store.dumpItems.isEmpty }

    /// 새 설치에만 안내를 띄운다. 이미 생각이 있으면 본 것으로 표시하고, 스크린샷 · 시험 실행에서는 띄우지 않는다.
    private func decideOnboarding() {
        if Self.forcesOnboarding {
            showOnboarding = true
            return
        }
        guard !hasSeenOnboarding else { return }
        if hasData { hasSeenOnboarding = true; return }
        guard !OnboardingView.isAutomatedLaunch else { return }
        showOnboarding = true
    }

    /// `-ForceOnboarding`: 쓰던 사람이어도 안내를 띄운다. 출시 빌드에는 없다.
    private static var forcesOnboarding: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-ForceOnboarding")
        #else
        false
        #endif
    }

    /// 한 생각을 세 번 넘게 이어 온 사람에게, 이어 쓰기를 마친 그 자리에서 평생 한 번만 Pro 를 권한다.
    /// 문턱(생각 개수)에는 닿지 않는, 앱을 가장 잘 쓰는 사람이 Pro 를 만나는 길이다.
    private func offerProAfterContinuing() {
        #if !os(macOS)
        let key = "pro.offeredAfterContinuing"
        guard pro.isLocked, !UserDefaults.standard.bool(forKey: key),
              let thread = store.mostRecentThread, thread.entries.count >= 3 else { return }
        UserDefaults.standard.set(true, forKey: key)
        paywallReason = .afterContinue
        #endif
    }

    /// 홈 위에 직접 띄운 창이 떠 있는가 (공유 · 파일 저장 같은 시스템 창은 빼고).
    private var isBehindSheet: Bool {
        showBrainDump || showDumpList || handoffSeed != nil || continueThread != nil || showSupport || paywallReason != nil || showGraduation
    }

    private var isPresentingSheet: Bool {
        showOnboarding || showBrainDump || showDumpList || handoffSeed != nil || continueThread != nil || exportFile != nil || showSupport || paywallReason != nil
    }

    #if DEBUG
    /// 스토어 스크린샷 전용 — `-ScreenshotScene` 이 가리키는 화면을 바로 연다 (ScreenshotScene.swift)
    private func openScreenshotScene() {
        switch ScreenshotScene.scene {
        case "continue", "bridge": continueThread = store.mostRecentThread
        case "thread": screenshotThreadID = store.mostRecentThread?.id
        case "dump": showBrainDump = true
        case "paywall": paywallReason = .settings
        case "settings": showSupport = true
        case "dumps": showDumpList = true
        default: break
        }
    }
    #endif

    // MARK: - 위젯·라이브 액티비티 딥링크 (thinkflow://continue?threadId=...)

    private func handleDeepLink(_ url: URL) {
        // 잠긴 위젯을 누른 사람 — 무엇이 잠겼는지 그 자리에서 보여 준다.
        if url == ProAccess.paywallURL {
            showBrainDump = false
            continueThread = nil
            paywallReason = pro.hasPro ? nil : .widget
            return
        }
        // thinkflow://handoff/thought?text=… — 다른 앱에서 넘어온 문장으로 새 생각 화면을 연다.
        if url.scheme == "thinkflow", url.host == "handoff", url.path == "/thought" {
            let raw = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "text" })?.value ?? ""
            // 줄바꿈은 생각을 여러 개로 가르므로 한 줄로 잇고, 길이를 자른다.
            let text = String(raw.split(whereSeparator: \.isWhitespace).joined(separator: " ").prefix(500))
            // 쓰던 글이 있으면 덮지 않는다.
            guard !text.isEmpty, !showBrainDump, handoffSeed == nil else { return }
            continueThread = nil
            handoffSeed = HandoffSeed(text: text)
            return
        }
        guard url.scheme == "thinkflow", url.host == "continue" else { return }

        let threadID = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?
            .first(where: { $0.name == "threadId" })?
            .value
            .flatMap(UUID.init(uuidString:))

        let target = threadID.flatMap { id in store.threads.first { $0.id == id } }
            ?? store.mostRecentThread
        guard let target else { return }

        showBrainDump = false
        continueThread = target
    }

    // MARK: - 내보내기 (백업) 메뉴

    private var exportMenu: some View {
        Menu {
            Button {
                exportMarkdown()
            } label: {
                Label("마크다운으로 내보내기", systemImage: "doc.text")
            }
            Button {
                exportJSON()
            } label: {
                Label("JSON으로 내보내기", systemImage: "curlybraces")
            }
        } label: {
            Image(systemName: "square.and.arrow.up")
        }
        .disabled(store.threads.isEmpty && store.dumpItems.isEmpty)
        .accessibilityLabel("내보내기")
        .accessibilityHint("모든 생각을 파일로 내보내 백업합니다")
    }

    private func exportMarkdown() {
        let markdown = ThoughtExporter.markdown(threads: store.threads, dumpItems: store.dumpItems)
        guard let data = markdown.data(using: .utf8),
              let url = try? ThoughtExporter.writeTemporaryFile(
                named: "이어생각-\(ThoughtExporter.fileDateStamp()).md",
                contents: data
              ) else { return }
        exportFile = ExportFile(url: url)
    }

    private func exportJSON() {
        guard let data = try? ThoughtExporter.jsonData(threads: store.threads, dumpItems: store.dumpItems),
              let url = try? ThoughtExporter.writeTemporaryFile(
                named: "이어생각-\(ThoughtExporter.fileDateStamp()).json",
                contents: data
              ) else { return }
        exportFile = ExportFile(url: url)
    }
    
    // MARK: - 새 홈 (새 디자인을 켰을 때)

    private var newFeed: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 맨 위에는 하나만: 고른 생각, 없으면 끊어둔 문장이 있는 가장 최근 줄기 (→ ThoughtStore.resumeThread)
            if let resume = store.resumeThread {
                resumeCard(resume)

                // 응원 부탁 (생각을 꽤 쌓아 온 Pro 에게만, 드물게)
                if pro.hasPro {
                    LeeoTipAskSlot<ThinkFlowSpec>(tipJar: ThinkFlowTip.tipJar,
                                                  reached: ThinkFlowTipMoments.reachedNow(in: store.threads))
                }

                let others = store.homeFeed.filter { $0.id != resume.id }
                if !others.isEmpty {
                    otherThreads(others)
                }
            } else {
                emptyState
            }
        }
        .padding(.horizontal, PostMetrics.side)
        .padding(.top, 8)
        .padding(.bottom, 24)
    }

    // MARK: - 여기서 이어서 (맨 위 카드 하나)

    private func resumeCard(_ thread: ThoughtThread) -> some View {
        let question = thread.bridge.nextQuestion
        let hasBridge = !question.isEmpty
        let last = thread.lastEntry
        return VStack(alignment: .leading, spacing: 14) {
            Button { open(thread) } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        ThoughtSymbol(kind: hasBridge ? .bridge : (last?.symbolKind ?? .memo), size: 24)
                        Text("여기서 이어서 · \(thread.lastWrittenAt.postAge)",
                             comment: "Home resume card header. %@ = relative time, e.g. '1 hr. ago'")
                            .font(.body.weight(.bold))
                            .foregroundStyle(hasBridge ? Color.bridgeText : Color.subInk)
                    }
                    Text(hasBridge ? question : (last?.content ?? thread.displayTitle))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color.ink)
                        .lineSpacing(3)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if let core = thread.latestCore, !core.content.isEmpty {
                        HStack(alignment: .top, spacing: 8) {
                            ThoughtSymbol(kind: .core, size: 20)
                            Text(core.content)
                                .font(.body)
                                .foregroundStyle(Color.subInk)
                                .lineLimit(3)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    Text(verbatim: "\(thread.emoji) \(thread.displayTitle)")
                        .font(.body.weight(.medium))
                        .foregroundStyle(Color.subInk)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)

            Button("이어서 생각하기") { continueThread = thread }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityHint("\(thread.displayTitle)에 생각을 이어 적습니다")
        }
        .padding(16)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay(alignment: .leading) {
            // 오늘 잇는 자리라는 표시: 왼쪽 주황 선
            if hasBridge {
                Capsule().fill(Color.bridge).frame(width: 4).padding(.vertical, 16)
                    .accessibilityHidden(true)
            }
        }
        .foldShown(split && thread.id == shownThread?.id)
        .contextMenu { threadMenu(thread) }
    }

    // MARK: - 다른 생각 (제목 + 끊어둔 문장 한 줄)

    private func otherThreads(_ threads: [ThoughtThread]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("다른 생각 \(threads.count)", comment: "Home section header. %lld = number of other thought threads")
                .leeoRolling(threads.count)
                .font(.body.weight(.bold))
                .foregroundStyle(Color.subInk)
                .padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(threads) { thread in
                    if thread.id != threads.first?.id {
                        Divider().overlay(Color.chip)
                    }
                    threadRow(thread)
                }
            }
            .padding(.horizontal, 14)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
        }
        .padding(.top, 24)
    }

    private func threadRow(_ thread: ThoughtThread) -> some View {
        let question = thread.bridge.nextQuestion
        // 아주 큰 글자에서는 '며칠 전' 을 아래로 내린다. 옆에 두면 제목이 몇 글자 폭으로 꺾인다.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))
        return Button { open(thread) } label: {
            layout {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: "\(thread.emoji) \(thread.displayTitle)")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.ink)
                        .lineLimit(2)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        DayPill()
                        Text(question.isEmpty ? String(localized: "아직 끊어둔 문장 없음", comment: "Home row: this thread has no bridge sentence yet") : question)
                            .font(.body)
                            .foregroundStyle(Color.subInk)
                            .lineLimit(2)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(thread.lastWrittenAt.postAge)
                    .font(.body)
                    .foregroundStyle(Color.subInk)
            }
            .padding(.vertical, 12)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foldShown(split && thread.id == shownThread?.id)
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: Text("이어서 생각하기")) { continueThread = thread }
        .contextMenu { threadMenu(thread) }
    }

    /// 줄에서 뺀 단추들(이어 쓰기 · 보내기)은 길게 누르면 나온다.
    @ViewBuilder
    private func threadMenu(_ thread: ThoughtThread) -> some View {
        Button {
            continueThread = thread
        } label: {
            Label("이어서 생각하기", systemImage: "arrow.turn.down.right")
        }
        TopThreadButton(thread: thread)
        Button {
            sharePayload = ThreadSharePayload(thread)
        } label: {
            Label("공유", systemImage: "paperplane")
        }
    }

    // MARK: - 아래 한 줄: 새 생각 적기 + 흩어진 메모

    private var composerBar: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            Button {
                showBrainDump = true
            } label: {
                Text("새 생각 적기…", comment: "Home bottom bar: opens the new thought composer")
                    .foregroundStyle(Color.subInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(QuietButtonStyle())
            .accessibilityLabel("생각 꺼내기")
            .keyboardShortcut("n")
            .accessibilityHint("머릿속 생각을 적어 새 스레드를 만듭니다")

            if !store.dumpItems.isEmpty {
                Button {
                    showDumpList = true
                } label: {
                    Text("흩어진 메모 \(store.dumpItems.count)",
                         comment: "Home bottom bar: opens the list of unsorted notes. %lld = count")
                        .leeoRolling(store.dumpItems.count)
                }
                .buttonStyle(QuietButtonStyle())
                .accessibilityHint(Text("흩어진 메모"))
            }
        }
        .padding(.horizontal, PostMetrics.side)
        .padding(.vertical, 8)
        .background(Color.appBackground)
    }

    // MARK: - 빈 상태 (첫 실행)

    private var emptyState: some View {
        VStack(spacing: 16) {
            // 아이콘의 두 조각: 어제 멈춘 생각 위에 오늘 잇는 생각
            HStack(spacing: -10) {
                DayPill().scaleEffect(2.4).offset(y: -10)
                DayPill(isToday: true).scaleEffect(2.4).offset(y: 10)
            }
            .frame(height: 64)

            VStack(spacing: 6) {
                Text("생각을 이어 나가 보세요")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("머릿속에 떠다니는 생각을 꺼내 두면\n다음에 이어서 더 깊이 생각할 수 있어요.")
                    .font(.body)
                    .foregroundStyle(Color.subInk)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    // MARK: - 지금 홈 (새 디자인을 켜지 않았을 때)
    //
    // 새 디자인을 모두에게 내는 배포에서 여기부터 struct 끝까지를 지운다.

    private var legacyFeed: some View {
        VStack(spacing: 0) {
            // 글쓰기 줄 (맨 위에서 바로 생각을 꺼낸다)
            legacyComposerRow
            Divider()

            if store.threads.isEmpty && store.dumpItems.isEmpty {
                emptyState
                    .padding(.horizontal, PostMetrics.side)
            }

            // 덤프 대기 중인 생각들
            if !store.dumpItems.isEmpty {
                legacyDumpQueueSection
            }

            // 피드: 한 줄 타임라인. 고른 생각, 그다음 가장 최근에 글을 쓴 스레드 순서 (→ ThoughtStore.homeFeed)
            let feed = store.homeFeed
            ForEach(feed) { thread in
                legacyPost(thread)

                // 응원 부탁 (생각을 꽤 쌓아 온 Pro 에게만, 드물게) — 첫 글 아래
                if thread.id == feed.first?.id, pro.hasPro {
                    LeeoTipAskSlot<ThinkFlowSpec>(tipJar: ThinkFlowTip.tipJar,
                                                  reached: ThinkFlowTipMoments.reachedNow(in: store.threads))
                        .padding(.horizontal, PostMetrics.side)
                }
            }

            Spacer(minLength: 40)
        }
    }

    // MARK: - 글쓰기 줄 (피드 맨 위)

    private var legacyComposerRow: some View {
        Button {
            showBrainDump = true
        } label: {
            PostRow {
                PostAvatar(kind: .thought("💭"))
            } content: {
                VStack(alignment: .leading, spacing: 2) {
                    PostAuthor()
                    Text("무슨 생각이에요?")
                        .font(.body)
                        .foregroundStyle(Color.subInk)
                }
            }
            .padding(.horizontal, PostMetrics.side)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("생각 꺼내기")
        .accessibilityAddTraits(.isButton)
        .keyboardShortcut("n")
        .accessibilityHint("머릿속 생각을 적어 새 스레드를 만듭니다")
    }

    // MARK: - 덤프 대기 목록 (아직 올리지 않은 글)

    private var legacyDumpQueueSection: some View {
        VStack(spacing: 0) {
            legacySectionHeader(title: "흩어진 메모", subtitle: "탭하면 생각 스레드가 됩니다")
            ForEach(store.dumpItems) { item in
                legacyDumpItemRow(item)
                Divider()
            }
        }
    }

    @ViewBuilder
    private func legacyDumpItemRow(_ item: DumpItem) -> some View {
        Button {
            // 칸이 다 찼으면 생각은 목록에 그대로 두고 페이월을 띄운다.
            if pro.canStartThread(existing: store.threads.count) {
                store.promoteDumpItemToThread(id: item.id)
            } else {
                paywallReason = .threadLimit
            }
        } label: {
            PostRow(avatarSize: PostMetrics.smallAvatar) {
                PostAvatar(kind: .thought("💭"), size: PostMetrics.smallAvatar)
                    .opacity(0.55)
            } content: {
                HStack(alignment: .top, spacing: 10) {
                    Text(item.content)
                        .font(.body)
                        .foregroundStyle(Color.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    if !item.photos.isEmpty {
                        Image(systemName: "photo")
                            .font(.subheadline)
                            .foregroundStyle(Color.subInk)
                            .accessibilityLabel("사진")
                    }
                    Image(systemName: "arrow.up.right")
                        .font(.subheadline)
                        .foregroundStyle(Color.subInk)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, PostMetrics.side)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("두 번 탭하면 생각 스레드로 만듭니다")
        .accessibilityAction(named: "삭제") {
            store.deleteDumpItem(id: item.id)
        }
        .contextMenu {
            Button(role: .destructive) {
                store.deleteDumpItem(id: item.id)
            } label: {
                Label("삭제", systemImage: "trash")
            }
        }
    }

    // MARK: - 피드의 글 하나

    @ViewBuilder
    private func legacyPost(_ thread: ThoughtThread) -> some View {
        Button { open(thread) } label: {
            LegacyThreadCardView(thread: thread, onContinue: { continueThread = thread })
        }
        .buttonStyle(.plain)
        .foldShown(split && thread.id == shownThread?.id)
        // 글 안의 답글 단추 · 끊어둔 문장이 글 링크에 묻혀도 동작으로 닿게
        .accessibilityAction(named: Text("이어서 생각하기")) { continueThread = thread }
        .contextMenu { threadMenu(thread) }
        Divider()
    }

    // MARK: - 피드 구획 제목

    private func legacySectionHeader(title: LocalizedStringKey, subtitle: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.ink)
            Text(subtitle)
                .font(.body)
                .foregroundStyle(Color.subInk)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, PostMetrics.side)
        .padding(.top, 20)
        .padding(.bottom, 8)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - 흩어진 메모 (아직 줄기가 되지 않은 생각들)

/// 꺼내 두기만 한 메모 목록. 누르면 생각 줄기가 된다.
private struct DumpListSheet: View {
    @Environment(ThoughtStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showPaywall = false
    private var pro: ProStore { .shared }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("탭하면 생각 스레드가 됩니다")
                        .font(.body)
                        .foregroundStyle(Color.subInk)
                        .padding(.horizontal, 4)
                    VStack(spacing: 0) {
                        ForEach(store.dumpItems) { item in
                            if item.id != store.dumpItems.first?.id {
                                Divider().overlay(Color.chip)
                            }
                            row(item)
                        }
                    }
                    .padding(.horizontal, 14)
                    .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
                }
                .padding(.horizontal, PostMetrics.side)
                .padding(.vertical, 12)
            }
            .background(Color.appBackground)
            .navigationTitle("흩어진 메모")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .barLeading) {
                    Button("닫기", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showPaywall) {
            ProPaywallView(reason: .threadLimit)
        }
        .onChange(of: store.dumpItems.isEmpty) { _, isEmpty in
            if isEmpty { dismiss() }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 360)
        #endif
    }

    private func row(_ item: DumpItem) -> some View {
        Button {
            // 칸이 다 찼으면 메모는 목록에 그대로 두고 페이월을 띄운다.
            if pro.canStartThread(existing: store.threads.count) {
                store.promoteDumpItemToThread(id: item.id)
            } else {
                showPaywall = true
            }
        } label: {
            HStack(alignment: .top, spacing: 10) {
                ThoughtSymbol(kind: .memo, size: 24)
                    .accessibilityHidden(true)
                Text(item.content)
                    .font(.body)
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if !item.photos.isEmpty {
                    Image(systemName: "photo")
                        .font(.subheadline)
                        .foregroundStyle(Color.subInk)
                        .accessibilityLabel("사진")
                }
            }
            .padding(.vertical, 12)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("두 번 탭하면 생각 스레드로 만듭니다")
        .accessibilityAction(named: "삭제") {
            store.deleteDumpItem(id: item.id)
        }
        .contextMenu {
            Button(role: .destructive) {
                store.deleteDumpItem(id: item.id)
            } label: {
                Label("삭제", systemImage: "trash")
            }
        }
    }
}

// MARK: - 아이폰 듀오 결과 쪽

/// 펼친 화면의 결과 쪽 판. 고른 스레드를 접혔을 때 밀어 넣던 그 화면 그대로 보여 준다.
private struct FoldThreadPane: View {
    let thread: ThoughtThread?

    var body: some View {
        NavigationStack {
            if let thread {
                ThreadDetailView(thread: thread)
                    .id(thread.id)
            } else {
                // 생각이 없을 때의 안내는 목록 쪽 빈 화면이 한다 — 여기는 비워 둔다.
                Color.appBackground
            }
        }
    }
}

private extension View {
    /// 첫 실행 안내 — 아이폰은 화면을 덮고, 맥은 창 위에 시트로.
    func onboardingCover<Content: View>(isPresented: Binding<Bool>, onDismiss: @escaping () -> Void,
                                        @ViewBuilder content: @escaping () -> Content) -> some View {
        #if os(macOS)
        sheet(isPresented: isPresented, onDismiss: onDismiss) { content().frame(width: 520, height: 640) }
        #else
        fullScreenCover(isPresented: isPresented, onDismiss: onDismiss, content: content)
        #endif
    }

    /// 펼친 화면에서 결과 쪽에 열린 글의 바탕을 살짝 눌러 둔다.
    func foldShown(_ isShown: Bool) -> some View {
        background(isShown ? Color.ink.opacity(0.06) : Color.clear, in: RoundedRectangle(cornerRadius: 12))
            .accessibilityAddTraits(isShown ? .isSelected : [])
    }
}

#Preview {
    HomeView()
        .environment(ThoughtStore())
}

// MARK: - 맨 위에 두기

/// 메뉴 한 줄: 이 생각을 홈 맨 위에 두거나, 이미 올려 둔 생각이면 내린다.
struct TopThreadButton: View {
    @Environment(ThoughtStore.self) private var store
    let thread: ThoughtThread

    var body: some View {
        if store.topThreadID == thread.id {
            Button {
                store.setTopThread(nil)
            } label: {
                Label("맨 위에서 내리기", systemImage: "pin.slash")
            }
        } else {
            Button {
                store.setTopThread(thread.id)
            } label: {
                Label("맨 위에 두기", systemImage: "pin")
            }
        }
    }
}
