import SwiftUI

/// 정리 단계(메모/정리/핵심/요약)를 나타내는 작은 표시. 심볼과 이름으로 가른다. 표시 전용.
struct LayerBadge: View {
    let entry: ThoughtEntry

    var body: some View {
        HStack(spacing: 5) {
            ThoughtSymbol(kind: entry.symbolKind, size: 18)
                .accessibilityHidden(true)
            Text(entry.layerLabel)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.subInk)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("정리 단계 \(entry.layerLabel)")
    }
}

// MARK: - 다시 들어올 때 되살릴 맥락 (홈의 이어서 카드 · 이어 쓰는 화면 공통)

extension ThoughtThread {
    /// 핵심(정제된 최신 생각) + 직전 생각 — 둘이 같으면 한 번만.
    var recapEntries: [ThoughtEntry] {
        var result: [ThoughtEntry] = []
        if let core = latestCore {
            result.append(core)
        }
        if let last = lastEntry, !result.contains(where: { $0.id == last.id }) {
            result.append(last)
        }
        return result
    }

    /// "4개 생각 · 2일 전 끊어둠 · 누적 45분"
    var metaLine: String {
        var parts: [String] = [String(localized: "\(entryCount)개 생각")]
        let days = daysSinceBridge
        if days > 0 {
            parts.append(String(localized: "\(days)일 전 끊어둠"))
        }
        if totalThinkingSeconds >= 60 {
            parts.append(String(localized: "누적 \(formattedThinkingTime)"))
        }
        return parts.joined(separator: " · ")
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 8) {
        LayerBadge(entry: ThoughtEntry(content: "", layer: 0))
        LayerBadge(entry: ThoughtEntry(content: "", layer: 1))
        LayerBadge(entry: ThoughtEntry(content: "", layer: 2))
        LayerBadge(entry: ThoughtEntry(content: "", layer: 3))
    }
    .padding()
}
