import SwiftUI
import LeeoKit
import PhotosUI

// MARK: - 화면 공통 부품
//
// 왼쪽에 얼굴이나 심볼, 오른쪽에 글. 주황은 끊어둔 문장과 주요 단추에만 쓴다 (→ ThoughtSymbol.swift).

enum PostMetrics {
    static let avatar: CGFloat = 36
    static let smallAvatar: CGFloat = 22
    static let gutter: CGFloat = 12
    static let side: CGFloat = 16
}

/// 글쓴이 얼굴. 생각 줄기는 사용자가 고른 이모지, 붙여 둔 자료와 끊어둔 문장은 그 뜻의 심볼.
struct PostAvatar: View {
    enum Kind {
        case thought(String)
        case reference
        case bridge
    }

    let kind: Kind
    var size: CGFloat = PostMetrics.avatar

    var body: some View {
        Group {
            switch kind {
            case .thought(let emoji):
                Text(emoji)
                    .font(.system(size: size * 0.5))
                    .frame(width: size, height: size)
                    .background(Color.chip, in: Circle())
            case .reference:
                ThoughtSymbol(kind: .reference, size: size)
            case .bridge:
                ThoughtSymbol(kind: .bridge, size: size)
            }
        }
        .accessibilityHidden(true)
    }
}

/// 스레드의 한 줄. `connectsDown` 이면 얼굴 아래로 다음 줄까지 선을 잇는다.
struct PostRow<Avatar: View, Content: View>: View {
    var connectsDown = false
    var avatarSize: CGFloat = PostMetrics.avatar
    /// 아래 줄과의 간격. 주지 않으면 선이 이어질 때만 띄운다.
    var gap: CGFloat?
    @ViewBuilder var avatar: () -> Avatar
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(alignment: .top, spacing: PostMetrics.gutter) {
            avatar()
                .frame(width: PostMetrics.avatar)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.bottom, gap ?? (connectsDown ? 16 : 0))
        .background(alignment: .topLeading) {
            if connectsDown {
                Capsule()
                    .fill(Color.ink.opacity(0.14))
                    .frame(width: 2)
                    .padding(.top, avatarSize + 5)
                    .padding(.bottom, 5)
                    .frame(width: PostMetrics.avatar)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// 답글의 이음선. 윗글의 얼굴 아래에서 내려와 이 글의 얼굴로 꺾여 들어오고,
/// 아래에 형제 답글(또는 큰 줄기의 다음 글)이 더 있으면 그 줄은 이 줄을 지나 계속 내려간다.
struct ThreadGuides: Shape {
    /// 한 단계 들여 쓰는 폭.
    static let step: CGFloat = 24
    /// 답글 얼굴 크기.
    static let avatar: CGFloat = 28

    let depth: Int
    /// 단계마다(0 ..< depth) 그 칸의 세로선이 이 줄을 지나 아래로 이어지는가.
    let guides: [Bool]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let top: CGFloat = -5                   // 윗줄의 선 끝과 맞닿게
        let bottom = rect.height - 5
        for level in 0 ..< depth {
            let x = CGFloat(level) * Self.step + PostMetrics.avatar / 2
            if level < guides.count, guides[level] {
                path.move(to: CGPoint(x: x, y: top))
                path.addLine(to: CGPoint(x: x, y: bottom))
            }
            if level == depth - 1 {
                // 윗글에서 내려와 이 글의 얼굴 옆으로 꺾인다
                let centerY = Self.avatar / 2
                let radius: CGFloat = 8
                path.move(to: CGPoint(x: x, y: top))
                path.addLine(to: CGPoint(x: x, y: centerY - radius))
                path.addQuadCurve(to: CGPoint(x: x + radius, y: centerY),
                                  control: CGPoint(x: x, y: centerY))
                path.addLine(to: CGPoint(x: CGFloat(depth) * Self.step + 2, y: centerY))
            }
        }
        return path
    }
}

/// 글쓴이 이름과 올린 때. 이름을 주지 않으면 '나'.
struct PostAuthor: View {
    var name: String = String(localized: "나")
    var date: Date?

    var body: some View {
        HStack(spacing: 6) {
            Text(name)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.ink)
                .lineLimit(1)
            if let date {
                Text(date.postAge)
                    .font(.body)
                    .foregroundStyle(Color.subInk)
                    .lineLimit(1)
            }
        }
    }
}

extension Date {
    /// 글 옆에 붙는 짧은 나이 — "3시간 전". 방금 쓴 글이 '0초 후' 로 읽히지 않게 1초는 지난 것으로 본다.
    var postAge: String {
        min(self, Date().addingTimeInterval(-1))
            .formatted(.relative(presentation: .numeric, unitsStyle: .narrow))
    }
}

/// 끊어둔 문장 카드. 이 앱에서 주황이 서는 자리다.
struct BridgeCard: View {
    var title: LocalizedStringKey = "끊어둔 문장"
    let text: String
    var lineLimit: Int?

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ThoughtSymbol(kind: .bridge)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body.weight(.bold))
                    .foregroundStyle(Color.bridgeText)
                Text(text)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .lineSpacing(3)
                    .lineLimit(lineLimit)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Color.bridgeSoft, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("끊어둔 문장: \(text)")
    }
}

/// 글 쓰는 칸. 상자 없이 글쓴이 줄 바로 아래에서 시작한다.
struct PostEditor: View {
    @Binding var text: String
    let placeholder: String
    var minHeight: CGFloat = 120
    var focus: FocusState<Bool>.Binding

    var body: some View {
        TextEditor(text: $text)
            .focused(focus)
            .scrollContentBackground(.hidden)
            .font(.body)
            .lineSpacing(4)
            .frame(minHeight: minHeight)
            // TextEditor 안쪽 여백만큼 당겨 글쓴이 이름과 왼쪽을 맞춘다
            .padding(.leading, -5)
            .overlay(alignment: .topLeading) {
                if text.isEmpty {
                    Text(placeholder)
                        .font(.body)
                        .foregroundStyle(Color.subInk)
                        .padding(.top, 8)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }
}

/// 화면에서 가장 중요한 단추 하나: 주황 바탕에 짙은 글자.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(isEnabled ? Color.onBridge : Color.subInk)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(isEnabled ? Color.bridge : Color.chip, in: RoundedRectangle(cornerRadius: 14))
            .contentShape(RoundedRectangle(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// 그다음 단추: 옅은 칸에 먹색 글자.
struct QuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 44)
            .background(Color.chip, in: RoundedRectangle(cornerRadius: 12))
            .contentShape(RoundedRectangle(cornerRadius: 12))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

// MARK: - 글자 크기

/// 앱 안 글자 크기. 고르지 않으면 기기 설정을 따른다.
enum PostTextSize: Int, CaseIterable, Identifiable {
    case system, small, standard, large, larger

    static let key = "postTextSize"
    var id: Int { rawValue }

    var label: String {
        switch self {
        case .system: return String(localized: "기기 설정대로")
        case .small: return String(localized: "작게")
        case .standard: return String(localized: "보통")
        case .large: return String(localized: "크게")
        case .larger: return String(localized: "더 크게")
        }
    }

    fileprivate var dynamicType: DynamicTypeSize? {
        switch self {
        case .system: return nil
        case .small: return .small
        case .standard: return .large
        case .large: return .xLarge
        case .larger: return .xxxLarge
        }
    }
}

private struct PostTextSizeModifier: ViewModifier {
    @AppStorage(PostTextSize.key) private var choice = PostTextSize.system
    @Environment(\.dynamicTypeSize) private var systemSize

    func body(content: Content) -> some View {
        content.dynamicTypeSize(choice.dynamicType ?? systemSize)
    }
}

extension View {
    /// 설정에서 고른 글자 크기를 이 화면 아래 전부에 입힌다.
    func postTextSize() -> some View { modifier(PostTextSizeModifier()) }
}

// MARK: - 사진

/// 글에 붙은 사진들. 높이를 맞춰 옆으로 늘어놓고, 누르면 크게 본다.
struct PostPhotos: View {
    let names: [String]
    var height: CGFloat = 220
    /// 주면 사진마다 빼기 단추가 붙는다 (글 쓰는 중).
    var onRemove: ((String) -> Void)?

    @State private var shown: Shown?
    /// 풀어 둔 사진. 파일은 `.task` 에서 메인 밖에서 읽는다 (→ PhotoStore.image).
    @State private var images: [String: CGImage] = [:]

    private struct Shown: Identifiable {
        let name: String
        var id: String { name }
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(names, id: \.self) { name in
                    if let image = images[name] ?? PhotoStore.cachedImage(named: name) {
                        Image(decorative: image, scale: 1)
                            .resizable()
                            .scaledToFit()
                            .frame(height: height)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.ink.opacity(0.08)))
                            .overlay(alignment: .topTrailing) {
                                if let onRemove {
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) { onRemove(name) }
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.title3)
                                            .symbolRenderingMode(.palette)
                                            .foregroundStyle(.white, .black.opacity(0.6))
                                            .padding(4)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("사진 삭제")
                                }
                            }
                            .onTapGesture { shown = Shown(name: name) }
                            .accessibilityLabel("사진")
                            .accessibilityAddTraits(.isImage)
                            .transition(.leeoBlur)
                    }
                }
            }
        }
        .task(id: names) {
            for name in names where images[name] == nil {
                if let image = await PhotoStore.image(named: name) {
                    withAnimation(.easeOut(duration: 0.3)) { images[name] = image }
                }
            }
        }
        .coverOrSheet(item: $shown) { photo in
            PhotoViewer(name: photo.name)
        }
    }
}

/// 사진 한 장을 화면 가득. 두 손가락으로 키우고, 두 번 누르면 원래대로.
private struct PhotoViewer: View {
    let name: String
    @Environment(\.dismiss) private var dismiss
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1
    @State private var loaded: CGImage?

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.ignoresSafeArea()
            if let image = loaded ?? PhotoStore.cachedImage(named: name) {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(zoom * pinch)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .gesture(
                        MagnifyGesture()
                            .updating($pinch) { value, state, _ in state = value.magnification }
                            .onEnded { value in zoom = min(max(zoom * value.magnification, 1), 4) }
                    )
                    .onTapGesture(count: 2) {
                        withAnimation(.easeInOut(duration: 0.2)) { zoom = zoom > 1 ? 1 : 2 }
                    }
                    .accessibilityLabel("사진")
            }
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.18), in: Circle())
            }
            .padding(12)
            .accessibilityLabel("닫기")
        }
        .task(id: name) { loaded = await PhotoStore.image(named: name) }
    }
}

/// 사진 고르기 단추. 고른 사진은 줄여서 저장하고 이름을 `photos` 에 더한다.
struct PhotoPickerButton: View {
    @Binding var photos: [String]
    @State private var picked: [PhotosPickerItem] = []

    var body: some View {
        PhotosPicker(selection: $picked, maxSelectionCount: 10, matching: .images) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.body)
                .foregroundStyle(Color.subInk)
                .frame(minWidth: 44, minHeight: 36, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("사진 추가")
        .onChange(of: picked) { _, items in
            guard !items.isEmpty else { return }
            picked = []
            Task {
                for item in items {
                    guard let data = try? await item.loadTransferable(type: Data.self) else { continue }
                    // 사진 줄이기 · JPEG 쓰기는 메인 스레드 밖에서 (여러 장이면 화면이 멈췄다).
                    guard let name = await Task.detached(priority: .userInitiated, operation: { PhotoStore.save(data) }).value
                    else { continue }
                    withAnimation(.easeInOut(duration: 0.2)) { photos.append(name) }
                }
            }
        }
    }
}

// MARK: - 스레드 공유

/// 스레드 하나를 글과 사진 그대로 다른 앱으로 보낼 묶음.
struct ThreadSharePayload: Identifiable {
    let id = UUID()
    let items: [Any]

    init(_ thread: ThoughtThread) {
        let photos = thread.chronologicalEntries.flatMap(\.photos).map(PhotoStore.url(for:))
        items = [ThoughtExporter.shareText(for: thread)] + photos
    }
}

struct ThreadShareButton: View {
    let thread: ThoughtThread
    @State private var payload: ThreadSharePayload?

    var body: some View {
        Button {
            payload = ThreadSharePayload(thread)
        } label: {
            Image(systemName: "paperplane")
                .frame(minWidth: 28, minHeight: 28, alignment: .leading)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("공유")
        .shareSheet(item: $payload) { $0.items }
    }
}

#Preview {
    VStack(spacing: 12) {
        BridgeCard(text: ThoughtThread.sampleThreads[0].bridge.nextQuestion)
        Button("이어서 생각하기") {}.buttonStyle(PrimaryButtonStyle())
        Button("여기서 끊어두기") {}.buttonStyle(QuietButtonStyle())
    }
    .padding()
    .background(Color.paper)
}
