import PhotoSortCore
import SwiftUI

/// Horizontaler Filmstreifen (88 pt): Fokus = Akzentrahmen, fixiertes Bild = weißer Rahmen.
public struct Filmstrip: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public static let height = 88.0

    public var items: [CompareItem]
    public var focusedID: CompareItem.ID?
    public var pinnedID: CompareItem.ID?
    public var onSelect: (CompareItem.ID) -> Void

    public init(items: [CompareItem], focusedID: CompareItem.ID?, pinnedID: CompareItem.ID? = nil,
                onSelect: @escaping (CompareItem.ID) -> Void) {
        self.items = items
        self.focusedID = focusedID
        self.pinnedID = pinnedID
        self.onSelect = onSelect
    }

    public var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: DK.Space.s) {
                    // Nicht `self` einfangen: Sonst trägt jede Kachel die ganze Liste mit, und SwiftUI vergleicht sie
                    // nach jeder Bewertung in jeder Kachel (Stillstand von Sekunden bei einigen Hundert Fotos).
                    ForEach(items) { [focusedID, pinnedID, onSelect] item in
                        FilmstripCell(item: item, isFocus: item.id == focusedID, isPinned: item.id == pinnedID,
                                      onSelect: onSelect)
                            .equatable()
                            .id(item.id)
                    }
                }
                .padding(.horizontal, DK.Space.m)
            }
            .onChange(of: focusedID, initial: true) { _, id in
                if let id { withAnimation(DK.Motion.fast(reduce: reduceMotion)) { proxy.scrollTo(id, anchor: .center) } }
            }
        }
        .frame(height: Self.height)
        .background(DK.Surface.panel)
        .overlay(alignment: .top) { Rectangle().fill(DK.Line.separator).frame(height: 1) }
        .accessibilityLabel("Filmstreifen")
    }
}

/// Kachel im Filmstreifen; `==` vergleicht nur, was sie zeigt.
private struct FilmstripCell: View, Equatable {
    let item: CompareItem
    let isFocus: Bool
    let isPinned: Bool
    let onSelect: (CompareItem.ID) -> Void

    nonisolated static func == (a: Self, b: Self) -> Bool {
        a.isFocus == b.isFocus && a.isPinned == b.isPinned && a.item == b.item
    }

    var body: some View {
        Button { [item, onSelect] in onSelect(item.id) } label: {
            CompareItemImage(item: item)
                .frame(width: 96, height: Filmstrip.height - 2 * DK.Space.m)
                .clipShape(RoundedRectangle(cornerRadius: DK.Radius.thumb))
                .overlay {
                    RoundedRectangle(cornerRadius: DK.Radius.thumb)
                        .strokeBorder(isPinned ? DK.Text.onPhoto : (isFocus ? DK.State.accent : .clear), lineWidth: 2)
                }
                .opacity(item.stars < 0 ? DK.State.rejectedDim : 1)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.accessibilityDescription + (isPinned ? L(", fixiert") : ""))
        .accessibilityAddTraits(isFocus ? .isSelected : [])
    }
}

#if DEBUG
#Preview("Filmstrip dunkel") {
    let items = CompareItem.samples(14)
    return Filmstrip(items: items, focusedID: "S4", pinnedID: "S3") { _ in }
        .frame(width: 720).preferredColorScheme(.dark)
}
#endif
