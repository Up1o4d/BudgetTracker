@testable import BudgetTracker
import SnapshotTesting
import SwiftUI
import Testing

@Suite(.snapshots(record: .missing))
struct LabeledSectionSnapshotTests {
    private static func view(trailing: String?) -> some View {
        LabeledSection(leading: "November 2026", trailing: trailing) {
            CardStackSection {
                Text("Row 1").padding(16)
                Text("Row 2").padding(16)
            }
        }
        .frame(width: 350)
    }

    // MARK: - Leading only

    @Test
    func labeledSection_leadingOnly_light() {
        let view = Self.view(trailing: nil)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func labeledSection_leadingOnly_dark() {
        let view = Self.view(trailing: nil)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Leading and trailing

    @Test
    func labeledSection_leadingAndTrailing_light() {
        let view = Self.view(trailing: "52 TXNS")
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func labeledSection_leadingAndTrailing_dark() {
        let view = Self.view(trailing: "52 TXNS")
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }
}
