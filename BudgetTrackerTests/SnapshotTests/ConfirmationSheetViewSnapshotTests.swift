@testable import BudgetTracker
import SnapshotTesting
import SwiftUI
import Testing

@Suite(.snapshots(record: .missing))
struct ConfirmationSheetViewSnapshotTests {
    // MARK: - Destructive

    @Test
    func confirmationSheetView_destructive_light() {
        let view = makeView(role: .destructive)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func confirmationSheetView_destructive_dark() {
        let view = makeView(role: .destructive)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Standard

    @Test
    func confirmationSheetView_standard_light() {
        let view = makeView(role: .standard)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func confirmationSheetView_standard_dark() {
        let view = makeView(role: .standard)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    private func makeView(role: ConfirmationRequest.Role) -> some View {
        ConfirmationSheetView(
            request: ConfirmationRequest(
                title: "Delete transaction?",
                message: "29,40 € at Whole Foods will be removed from your spending totals. This can't be undone.",
                confirmTitle: "Delete",
                confirmSystemImage: role == .destructive ? "trash" : nil,
                role: role,
                onConfirm: {}
            ),
            onConfirm: {},
            onCancel: {}
        )
        .frame(width: 375)
    }
}
