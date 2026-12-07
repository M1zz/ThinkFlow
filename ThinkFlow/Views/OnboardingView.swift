import SwiftUI
import LeeoKit

/// 처음 연 사람에게 이 앱의 한 바퀴를 직접 해 보게 한다.
/// 샘플 생각에 문장을 끊어 두고 → 다음에 열었을 때 그 문장에서 이어 쓰고 → 내 첫 생각으로 시작한다.
/// 연습은 저장하지 않는다. 데이터가 없는 새 설치에만 뜬다 (HomeView).
struct OnboardingView: View {
    /// `startFirst` — 마지막에 "첫 생각 꺼내기" 를 눌렀는가.
    var onFinish: (_ startFirst: Bool) -> Void

    @State private var step = 0
    @State private var bridge = String(localized: "아침에 걸으면 머리가 맑아지는 건 아마도")
    @State private var continued = ""
    @FocusState private var isBridgeFocused: Bool
    @FocusState private var isContinueFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let emoji = "🚶"
    private static let stepCount = 3

    /// 스토어 스크린샷 · 시험으로 띄운 실행이면 띄우지 않는다.
    static var isAutomatedLaunch: Bool {
        UserDefaults.standard.string(forKey: "ScreenshotScene") != nil
            || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    private var trimmedBridge: String { bridge.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedContinued: String { continued.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    progressDots
                    switch step {
                    case 0: stopStep
                    case 1: continueStep
                    default: startStep
                    }
                }
                .frame(maxWidth: 560, alignment: .leading)
                .padding(.horizontal, PostMetrics.side)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
            }
            #if !os(visionOS)
            .scrollDismissesKeyboard(.interactively)
            #endif
            .background(Color.appBackground)
            .safeAreaInset(edge: .bottom) { bottomBar }
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .barLeading) {
                    if step < Self.stepCount - 1 {
                        Button("건너뛰기") {
                            LeeoAnalyticsCenter.track(.custom(name: "onboarding_skipped", parameters: [:]))
                            onFinish(false)
                        }
                    }
                }
            }
        }
        .interactiveDismissDisabled()
    }

    // MARK: - 단계 표시

    private var progressDots: some View {
        HStack(spacing: 6) {
            ForEach(0 ..< Self.stepCount, id: \.self) { index in
                Capsule()
                    .fill(index == step ? Color.orange : Color.primary.opacity(0.15))
                    .frame(width: index == step ? 20 : 6, height: 6)
            }
        }
        .accessibilityHidden(true)
    }

    private func header(_ title: LocalizedStringKey, _ message: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.title2.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineSpacing(3)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// 샘플 생각 한 줄 — 연습할 스레드의 첫 글.
    private var sampleThought: some View {
        PostRow(connectsDown: true) {
            PostAvatar(kind: .thought(Self.emoji))
        } content: {
            VStack(alignment: .leading, spacing: 2) {
                PostAuthor()
                Text("요즘 아침마다 20분씩 걸었더니 오후까지 머리가 맑다.")
                    .font(.body)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - 1. 문장 중간에서 멈추기

    private var stopStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            header("쓰다가, 문장 중간에서 멈춰요",
                   "다 쓰고 끝내지 말고 아직 쓸 게 남았을 때 끊어 두세요. 다음에 바로 거기서 이어져요.")

            VStack(alignment: .leading, spacing: 0) {
                sampleThought
                PostRow(avatarSize: PostMetrics.smallAvatar) {
                    PostAvatar(kind: .bridge, size: PostMetrics.smallAvatar)
                } content: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("끊어둔 문장")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.bridgeText)
                        PostEditor(text: $bridge,
                                   placeholder: String(localized: "다음에 이어 쓸 문장"),
                                   minHeight: 90,
                                   focus: $isBridgeFocused)
                            .accessibilityLabel("끊어둔 문장")
                            .accessibilityHint("마음대로 고쳐도 돼요. 일부러 문장을 끝맺지 마세요.")
                    }
                }
            }

            Text("마음대로 고쳐도 돼요. 일부러 문장을 끝맺지 마세요.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }

    // MARK: - 2. 다음에 열면 거기서 이어 쓰기

    private var continueStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            header("다음에 열면, 거기서 이어져요",
                   "며칠 뒤에 열어도 처음부터 다시 떠올릴 필요가 없어요. 끊어 둔 문장 뒤에 이어서 써 보세요.")

            Label("사흘 뒤", systemImage: "clock.arrow.circlepath")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 0) {
                sampleThought
                PostRow {
                    PostAvatar(kind: .thought(Self.emoji))
                } content: {
                    VStack(alignment: .leading, spacing: 2) {
                        PostAuthor()
                        Text("여기서 끊어뒀어요")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.bridgeText)
                            .padding(.top, 2)
                        PostEditor(text: $continued,
                                   placeholder: String(localized: "지금 이어지는 생각"),
                                   minHeight: 120,
                                   focus: $isContinueFocused)
                            .accessibilityLabel("지금 이어지는 생각")
                    }
                }
            }
        }
        .onAppear { isContinueFocused = true }
    }

    // MARK: - 3. 내 생각으로 시작

    private var startStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            header("이제 내 생각을 꺼내 볼까요?",
                   "방금 쓴 건 연습이라 저장하지 않았어요. 머릿속에 맴도는 생각 하나로 시작해 보세요.")

            VStack(alignment: .leading, spacing: 0) {
                sampleThought
                PostRow {
                    PostAvatar(kind: .thought(Self.emoji))
                } content: {
                    VStack(alignment: .leading, spacing: 2) {
                        PostAuthor()
                        Text(trimmedContinued)
                            .font(.body)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            .opacity(0.6)
        }
    }

    // MARK: - 아래 단추

    private var bottomBar: some View {
        VStack(spacing: 8) {
            switch step {
            case 0:
                primaryButton("여기서 끊어두기", disabled: trimmedBridge.isEmpty) {
                    continued = trimmedBridge + " "
                    go(to: 1)
                }
            case 1:
                // 끊어 둔 문장 뒤에 무엇이든 더 써야 이어 쓴 것이다.
                primaryButton("이어 썼어요", disabled: trimmedContinued.count <= trimmedBridge.count) {
                    isContinueFocused = false
                    go(to: 2)
                }
            default:
                primaryButton("첫 생각 꺼내기", disabled: false) {
                    LeeoAnalyticsCenter.track(.custom(name: "onboarding_completed", parameters: [:]))
                    onFinish(true)
                }
                Button("나중에") {
                    LeeoAnalyticsCenter.track(.custom(name: "onboarding_completed", parameters: [:]))
                    onFinish(false)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .frame(minHeight: 44)
            }
        }
        .frame(maxWidth: 560)
        .padding(.horizontal, PostMetrics.side)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .background(Color.appBackground)
    }

    private func primaryButton(_ title: LocalizedStringKey, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 32)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(Color.bridgeText)
        .disabled(disabled)
    }

    private func go(to next: Int) {
        if reduceMotion {
            step = next
        } else {
            withAnimation(.easeInOut(duration: 0.25)) { step = next }
        }
    }
}

#Preview {
    OnboardingView { _ in }
}
