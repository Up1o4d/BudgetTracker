import SwiftUI

/// The app's card shape: `bgSurface` fill and a 1pt border, rounded by `CornerRadius.card`.
///
/// The single place cards are drawn: `.cardBackground()`, `CardListSection` and
/// `CardStackSection` all use it. Pass a `tint` (e.g. a category color) for a toned-down border
/// and a faint gradient wash in that color. The tint is ignored while the view is redacted.
struct CardSurface: View {
    private static let tintBorderOpacity = 0.27
    private static let tintGradientOpacity = 0.07
    private static let tintGradientFadeEnd = 0.7

    @Environment(\.redactionReasons) private var redactionReasons

    var tint: Color? = nil

    private var activeTint: Color? {
        redactionReasons.isEmpty ? tint : nil
    }

    private var borderColor: Color {
        activeTint?.opacity(Self.tintBorderOpacity) ?? .borderSubtle
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: CornerRadius.card)
        ZStack {
            shape.fill(Color.bgSurface)
            if let activeTint {
                shape.fill(
                    LinearGradient(
                        stops: [
                            .init(color: activeTint.opacity(Self.tintGradientOpacity), location: 0),
                            .init(color: activeTint.opacity(0), location: Self.tintGradientFadeEnd),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            }
            shape.strokeBorder(borderColor, lineWidth: 1)
        }
    }
}
