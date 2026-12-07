import SwiftUI

/// A group of rows drawn as one bordered card, for use in stacks and scroll views.
///
/// Children are stacked with a hairline between them, inside a single card background that
/// matches `.cardBackground()`. Children supply their own padding. The optional header sits
/// above the card; spacing above the section comes from the surrounding stack.
///
/// Inside a `List`, use `CardListSection` instead: same API and look, but keeps cell reuse.
struct CardStackSection<Header: View, Content: View>: View {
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
        VStack(alignment: .leading, spacing: CardSectionMetrics.headerBottomSpacing) {
            if let header {
                header
            }

            VStack(spacing: 0) {
                Group(subviews: content) { subviews in
                    ForEach(Array(subviews.enumerated()), id: \.element.id) { index, subview in
                        subview
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .overlay(alignment: .top) {
                                if index > 0 {
                                    CardHairline()
                                }
                            }
                    }
                }
            }
            .background { CardSurface() }
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.card))
        }
    }
}

// MARK: - Previews

#Preview("Sections") {
    ScrollView {
        VStack(spacing: 16) {
            CardStackSection {
                Text("Single row").padding(16)
            } header: {
                SectionLabel(leading: "Single", trailing: "1 row")
            }

            CardStackSection {
                ForEach(["Row 1", "Row 2"], id: \.self) { Text($0).padding(16) }
            } header: {
                SectionLabel(leading: "Two rows")
            }

            CardStackSection {
                Text("Static row").padding(16)
                Text("Static row, secondary")
                    .foregroundStyle(Color.textSecondary)
                    .padding(16)
                ForEach(["ForEach row 1", "ForEach row 2"], id: \.self) { Text($0).padding(16) }
            } header: {
                SectionLabel(leading: "Mixed, four rows")
            }

            CardStackSection {
                Text("No header").padding(16)
            }
        }
        .padding(16)
    }
    .screenDefaults()
}
