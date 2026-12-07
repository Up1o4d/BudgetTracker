import SwiftUI

extension View {
    /// Applies the standard surface-card background used by grouped content sections.
    ///
    /// Pads the content by 16pt and draws a `CardSurface` behind it. Pass a `tint` (e.g. a
    /// category color) to give the card a toned-down border and a faint gradient wash in that
    /// color. The tint is ignored while the view is redacted.
    func cardBackground(tint: Color? = nil) -> some View {
        padding(16)
            .background { CardSurface(tint: tint) }
    }
}
