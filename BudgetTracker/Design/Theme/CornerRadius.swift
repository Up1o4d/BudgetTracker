import CoreGraphics

/// Corner radius tokens, named by the element they shape.
enum CornerRadius {
    /// Content cards: `.cardBackground()` and `CardListSection`.
    static let card: CGFloat = 20
    /// Text fields (`AppTextField`).
    static let field: CGFloat = 16
    /// Large (54pt) category icon tile.
    static let iconTileLarge: CGFloat = 16
    /// Buttons (`PrimaryButtonStyle`).
    static let button: CGFloat = 11
    /// Regular (32pt) category icon tile, and placeholders sized like one.
    static let iconTile: CGFloat = 8
    /// Small (20pt) category icon tile.
    static let iconTileSmall: CGFloat = 5
    /// Small color swatches, e.g. chart legend markers.
    static let swatch: CGFloat = 2
}
