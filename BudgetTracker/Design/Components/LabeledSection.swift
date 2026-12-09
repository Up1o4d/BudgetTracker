import SwiftUI

/// A `SectionLabel` header above a section, for use in stacks and scroll views.
///
/// The parent screen owns section headers: section views are card-only, and the screen wraps
/// them in `LabeledSection`. Apply loading modifiers (`.redacted`, `.shimmering()`) to the
/// content, not the wrapper, so the header stays readable.
///
/// Inside a `List`, use `CardListSection`'s `header:` instead, so the header stays its own row.
struct LabeledSection<Content: View>: View {
    private let leading: String
    private let trailing: String?
    private let content: Content

    init(leading: String, trailing: String? = nil, @ViewBuilder content: () -> Content) {
        self.leading = leading
        self.trailing = trailing
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: CardSectionMetrics.headerBottomSpacing) {
            SectionLabel(leading: leading, trailing: trailing)
            content
        }
    }
}

// MARK: - Previews

#Preview("Sections") {
    ScrollView {
        VStack(spacing: 16) {
            LabeledSection(leading: "Leading only") {
                CardStackSection {
                    Text("Row 1").padding(16)
                    Text("Row 2").padding(16)
                }
            }

            LabeledSection(leading: "November 2026", trailing: "52 TXNS") {
                CardStackSection {
                    Text("Single row").padding(16)
                }
            }

            LabeledSection(leading: "Card background") {
                Text("Any card content")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardBackground()
            }
        }
        .padding(16)
    }
    .screenDefaults()
}
