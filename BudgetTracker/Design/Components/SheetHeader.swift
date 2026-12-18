import SwiftUI

/// Title + circular close button shown at the top of every modal sheet.
struct SheetHeader: View {
    private let title: Text
    let onClose: () -> Void

    init(title: LocalizedStringResource, onClose: @escaping () -> Void) {
        self.title = Text(title)
        self.onClose = onClose
    }

    /// For titles that are already localized (e.g. passed in by a caller). Labelled `verbatim:`
    /// so string literals keep resolving to the localized initializer above.
    init(verbatim title: String, onClose: @escaping () -> Void) {
        self.title = Text(verbatim: title)
        self.onClose = onClose
    }

    var body: some View {
        HStack {
            title
                .textStyle(.titleMD)

            Spacer()

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .padding(10)
                    .background(
                        Circle()
                            .fill(Color.bgSurface)
                            .stroke(Color.borderSubtle, lineWidth: 1)
                    )
            }
        }
        .padding(.vertical, 16)
    }
}

#Preview {
    SheetHeader(title: "screen.transactionForm.title", onClose: {})
        .padding(.horizontal, 16)
        .screenDefaults()
}
