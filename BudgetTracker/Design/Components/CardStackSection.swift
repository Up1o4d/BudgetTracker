import SwiftUI

/// A group of rows drawn as one bordered card, for use in stacks and scroll views.
///
/// Children are stacked with a hairline between them, inside a single card background that
/// matches `.cardBackground()`. Children supply their own padding. For a header, the parent
/// screen wraps the section in `LabeledSection`.
///
/// Inside a `List`, use `CardListSection` instead: same look, but keeps cell reuse.
struct CardStackSection<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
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

// MARK: - Previews

#Preview("Sections") {
    ScrollView {
        VStack(spacing: 16) {
            LabeledSection(leading: "Single", trailing: "1 row") {
                CardStackSection {
                    Text("Single row").padding(16)
                }
            }

            LabeledSection(leading: "Two rows") {
                CardStackSection {
                    ForEach(["Row 1", "Row 2"], id: \.self) { Text($0).padding(16) }
                }
            }

            LabeledSection(leading: "Mixed, four rows") {
                CardStackSection {
                    Text("Static row").padding(16)
                    Text("Static row, secondary")
                        .foregroundStyle(Color.textSecondary)
                        .padding(16)
                    ForEach(["ForEach row 1", "ForEach row 2"], id: \.self) { Text($0).padding(16) }
                }
            }

            CardStackSection {
                Text("No header").padding(16)
            }
        }
        .padding(16)
    }
    .screenDefaults()
}
