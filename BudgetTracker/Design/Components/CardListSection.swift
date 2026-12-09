import SwiftUI

/// A group of List rows drawn as one bordered card, matching `.cardBackground()`.
///
/// Use inside a `.listStyle(.plain)` List. Every child of `content` becomes its own row (so the
/// List keeps reusing cells), and each row draws its slice of the card: rounded top, straight
/// middle or rounded bottom, with a hairline between rows. Children supply their own padding.
/// The optional header is a regular row above the card, so it scrolls with the content.
///
/// Rows shorter than the List's default minimum height (e.g. a `SectionLabel` header) get
/// stretched; set `.environment(\.defaultMinListRowHeight, 0)` on the List to avoid that.
///
/// Outside a List (stacks, scroll views), use `CardStackSection`: same look, with the header
/// supplied by wrapping it in `LabeledSection`.
struct CardListSection<Header: View, Content: View>: View {
    private let header: Header?
    private let content: Content

    init(@ViewBuilder content: () -> Content) where Header == EmptyView {
        self.header = nil
        self.content = content()
    }

    init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header) {
        self.header = header()
        self.content = content()
    }

    var body: some View {
        if let header {
            header
                .padding(.top, 12)
                .padding(.bottom, CardSectionMetrics.headerBottomSpacing)
                .cardListRowDefaults()
        }

        Group(subviews: content) { subviews in
            ForEach(Array(subviews.enumerated()), id: \.element.id) { index, subview in
                subview
                    .modifier(CardRowSliceModifier(position: CardRowPosition(index: index, count: subviews.count)))
                    .cardListRowDefaults()
            }
        }
    }
}

// MARK: - Row slice

private enum CardRowPosition {
    case single, first, middle, last

    init(index: Int, count: Int) {
        switch (index, count) {
        case (_, 1): self = .single
        case (0, _): self = .first
        case (count - 1, _): self = .last
        default: self = .middle
        }
    }

    /// Whether this row shows the card's top edge (rounded corners, no hairline above).
    var showsTopEdge: Bool { self == .single || self == .first }
    var showsBottomEdge: Bool { self == .single || self == .last }
}

/// Draws the full card shape extended past the row's open edges, then clips it to the row, so
/// side borders line up across rows and the corners are exact.
private struct CardRowSliceModifier: ViewModifier {
    private static let radius = CornerRadius.card

    let position: CardRowPosition

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                CardSurface()
                    .padding(.top, position.showsTopEdge ? 0 : -Self.radius)
                    .padding(.bottom, position.showsBottomEdge ? 0 : -Self.radius)
            }
            .overlay(alignment: .top) {
                if !position.showsTopEdge {
                    CardHairline()
                }
            }
            .clipShape(Rectangle())
    }
}

private extension View {
    func cardListRowDefaults() -> some View {
        self
            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

// MARK: - Previews

#Preview("Sections") {
    List {
        CardListSection {
            Text("Single row").padding(16)
        } header: {
            SectionLabel(leading: "Single", trailing: "1 row")
        }

        CardListSection {
            ForEach(["Row 1", "Row 2"], id: \.self) { Text($0).padding(16) }
        } header: {
            SectionLabel(leading: "Two rows")
        }

        CardListSection {
            Text("Static row").padding(16)
            Text("Static row, secondary")
                .foregroundStyle(Color.textSecondary)
                .padding(16)
            ForEach(["ForEach row 1", "ForEach row 2"], id: \.self) { Text($0).padding(16) }
        } header: {
            SectionLabel(leading: "Mixed, four rows")
        }
    }
    .listStyle(.plain)
    .scrollContentBackground(.hidden)
    .environment(\.defaultMinListRowHeight, 0)
    .screenDefaults()
}
