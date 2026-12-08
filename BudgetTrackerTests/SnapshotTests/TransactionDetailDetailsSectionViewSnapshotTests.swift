@testable import BudgetTracker
import SnapshotTesting
import SwiftUI
import Testing

@Suite(.snapshots(record: .missing))
struct TransactionDetailDetailsSectionViewSnapshotTests {
    private static let date = Date(timeIntervalSince1970: 1_792_000_000)

    private static func view(category: BudgetTracker.Category) -> some View {
        TransactionDetailDetailsSectionView(
            transaction: Transaction(id: "52", amount: 29.40, vendor: "Whole Foods", categoryId: category.id, date: date),
            category: category
        )
        .frame(width: 350)
    }

    // MARK: - Default

    @Test
    func transactionDetailDetailsSectionView_default_light() {
        let view = Self.view(category: .groceries)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func transactionDetailDetailsSectionView_default_dark() {
        let view = Self.view(category: .groceries)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Unknown category

    @Test
    func transactionDetailDetailsSectionView_unknownCategory_light() {
        let view = Self.view(category: .unknown)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func transactionDetailDetailsSectionView_unknownCategory_dark() {
        let view = Self.view(category: .unknown)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }
}
