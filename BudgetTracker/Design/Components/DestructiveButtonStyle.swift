import SwiftUI

/// Outlined red button for irreversible actions, e.g. "Delete transaction".
///
/// `isLoading` swaps the label for a spinner while the action runs. The label stays in the layout
/// (hidden), so the button keeps its size, and the red styling stays even though callers disable
/// the button meanwhile — it reads as "working", not "unavailable".
struct DestructiveButtonStyle: ButtonStyle {
    var isFullWidth: Bool = false
    var isLoading: Bool = false

    @Environment(\.isEnabled) private var isEnabled

    private var isActive: Bool { isEnabled || isLoading }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .textStyle(.bodyMDSemibold)
            .opacity(isLoading ? 0 : 1)
            .overlay {
                if isLoading {
                    ProgressView()
                        .tint(Color.statusNegative)
                }
            }
            .foregroundStyle(isActive ? Color.statusNegative : Color.textTertiary)
            .padding(16)
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.button)
                    .stroke(isActive ? Color.statusNegative.opacity(0.33) : Color.borderSubtle, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: CornerRadius.button))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

#Preview {
    VStack(spacing: 16) {
        Button(role: .destructive) {} label: {
            Label("Delete transaction", systemImage: "trash")
        }
        .buttonStyle(DestructiveButtonStyle())

        Button(role: .destructive) {} label: {
            Label("Delete transaction", systemImage: "trash")
        }
        .buttonStyle(DestructiveButtonStyle(isFullWidth: true))

        Button(role: .destructive) {} label: {
            Label("Delete transaction", systemImage: "trash")
        }
        .buttonStyle(DestructiveButtonStyle(isFullWidth: true))
        .disabled(true)

        Button(role: .destructive) {} label: {
            Label("Delete transaction", systemImage: "trash")
        }
        .buttonStyle(DestructiveButtonStyle(isFullWidth: true, isLoading: true))
        .disabled(true)
    }
    .padding()
    .screenDefaults()
}
