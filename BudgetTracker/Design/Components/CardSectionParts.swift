import SwiftUI

// Building blocks for `CardListSection`, `CardStackSection` and `LabeledSection`, so they always
// look the same.
// Not for direct use in screens. The card itself is drawn by `CardSurface`.

/// The full-width line between two rows of a card, inset so it meets the side borders.
struct CardHairline: View {
    var body: some View {
        Rectangle()
            .fill(Color.borderSubtle)
            .frame(height: 1)
            .padding(.horizontal, 1)
    }
}

enum CardSectionMetrics {
    /// Gap between a section's header and its card.
    static let headerBottomSpacing: CGFloat = 8
}
