import SwiftUI

// MARK: - 색: 회색은 어제, 주황은 오늘
//
// 주황은 끊어둔 문장과 '이어서 생각하기' 같은 주요 단추에만 쓴다. 나머지는 원고지색과 먹색.
// 값은 에셋(기본 · 고대비 · 다크 · 다크 고대비)에 있고, Xcode 가 `Color.paper` 같은 이름을 만들어 준다.
// 앱과 위젯의 에셋에 같은 이름으로 둔다.
//
//   paper       바탕 원고지
//   card        원고지 위에 올린 카드
//   chip        옅은 칸 (심볼 바탕, 입력칸, 둘째 단추)
//   ink         글자
//   subInk      보조 글자
//   bridge      이음 주황: 끊어둔 문장 심볼과 주요 단추의 바탕
//   onBridge    주황 위의 짙은 글자 (흰 글자는 대비가 모자란다)
//   bridgeText  주황 글자
//   bridgeSoft  끊어둔 문장 카드의 바탕
//   yesterday   어제 회색: 지난 생각을 가리키는 도형에만. 글자로 쓰지 않는다

// MARK: - 뜻마다 다른 심볼

/// 한 줄이 무엇인지 모양과 채움으로 가른다(색으로 가르지 않는다).
/// 핵심만 꽉 찬 먹색, 끊어둔 문장만 주황, 자료만 테두리.
struct ThoughtSymbol: View {
    enum Kind {
        case memo, organized, core, summary, reference, bridge

        var systemImage: String {
            switch self {
            case .memo: "pencil"
            case .organized: "text.alignleft"
            case .core: "diamond.fill"
            case .summary: "quote.opening"
            case .reference: "paperclip"
            case .bridge: "arrow.turn.down.right"
            }
        }

        var label: String {
            switch self {
            case .memo: String(localized: "메모")
            case .organized: String(localized: "정리")
            case .core: String(localized: "핵심")
            case .summary: String(localized: "요약")
            case .reference: String(localized: "자료")
            case .bridge: String(localized: "끊어둔 문장")
            }
        }
    }

    let kind: Kind
    var size: CGFloat = 28

    var body: some View {
        Image(systemName: kind.systemImage)
            .font(.system(size: size * (kind == .core ? 0.4 : 0.48), weight: .bold))
            .foregroundStyle(foreground)
            .frame(width: size, height: size)
            .background(fill, in: Circle())
            .overlay {
                if kind == .reference {
                    Circle().strokeBorder(Color.subInk, lineWidth: 1.5)
                }
            }
            .accessibilityLabel(kind.label)
    }

    private var fill: Color {
        switch kind {
        case .core: .ink
        case .bridge: .bridge
        case .reference: .clear
        default: .chip
        }
    }

    private var foreground: Color {
        switch kind {
        case .core: .paper
        case .bridge: .onBridge
        case .reference: .subInk
        default: .ink
        }
    }
}

extension ThoughtEntry {
    /// 이 줄의 뜻: 붙인 자료이거나, 내 생각의 정리 단계.
    var symbolKind: ThoughtSymbol.Kind {
        if isReference { return .reference }
        switch layer {
        case 1: return .organized
        case 2: return .core
        case 3: return .summary
        default: return .memo
        }
    }
}

/// 어제 멈춘 생각(회색)과 오늘 잇는 생각(주황)을 가리키는 작은 알약. 아이콘의 두 조각과 같은 뜻이다.
struct DayPill: View {
    var isToday = false

    var body: some View {
        Capsule()
            .fill(isToday ? Color.bridge : Color.yesterday)
            .frame(width: 18, height: 12)
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 12) {
        ThoughtSymbol(kind: .memo)
        ThoughtSymbol(kind: .organized)
        ThoughtSymbol(kind: .core)
        ThoughtSymbol(kind: .summary)
        ThoughtSymbol(kind: .reference)
        ThoughtSymbol(kind: .bridge)
    }
    .padding()
    .background(Color.paper)
}
