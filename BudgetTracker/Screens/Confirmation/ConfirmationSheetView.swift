import SwiftUI

/// Confirm/cancel sheet for a `ConfirmationRequest`, sized to its content so the buttons sit
/// right under the message. Presented by `RootView` for `AppSheet.confirmation`; the close button
/// and Cancel both call `onCancel`.
struct ConfirmationSheetView: View {
    let request: ConfirmationRequest
    let onConfirm: () -> Void
    let onCancel: () -> Void

    /// Measured content height, used as the sheet's only detent. Starts at a plausible value so
    /// the first frame isn't a zero-height sheet.
    @State private var contentHeight: CGFloat = 280

    var body: some View {
        VStack(spacing: 16) {
            SheetHeader(verbatim: request.title, onClose: onCancel)

            Text(verbatim: request.message)
                .textStyle(.bodyMD)
                .foregroundStyle(Color.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 8) {
                confirmButton

                Button(action: onCancel) {
                    Text("common.cancel")
                        .textStyle(.bodyMD)
                        .foregroundStyle(Color.textSecondary)
                        .padding(12)
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
            if height > 0 { contentHeight = height }
        }
        .presentationDragIndicator(.visible)
        .presentationDetents([.height(contentHeight)])
        .screenDefaults()
    }

    @ViewBuilder
    private var confirmButton: some View {
        let button = Button(action: onConfirm) {
            if let systemImage = request.confirmSystemImage {
                Label(request.confirmTitle, systemImage: systemImage)
            } else {
                Text(verbatim: request.confirmTitle)
            }
        }

        switch request.role {
        case .destructive:
            button.buttonStyle(DestructiveButtonStyle(isFullWidth: true))
        case .standard:
            button.buttonStyle(PrimaryButtonStyle(isFullWidth: true))
        }
    }
}

#Preview("Destructive") {
    Color.clear.sheet(isPresented: .constant(true)) {
        ConfirmationSheetView(
            request: .init(
                title: "Delete transaction?",
                message: "29,40 € at Whole Foods will be removed from your spending totals. This can't be undone.",
                confirmTitle: "Delete",
                confirmSystemImage: "trash",
                role: .destructive,
                onConfirm: {}
            ),
            onConfirm: {},
            onCancel: {}
        )
    }
}

#Preview("Standard") {
    Color.clear.sheet(isPresented: .constant(true)) {
        ConfirmationSheetView(
            request: .init(
                title: "Reset budget?",
                message: "Your monthly budget will be cleared.",
                confirmTitle: "Reset",
                onConfirm: {}
            ),
            onConfirm: {},
            onCancel: {}
        )
    }
}
