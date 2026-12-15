@testable import BudgetTracker
import SnapshotTesting
import SwiftUI
import Testing

@Suite(.snapshots(record: .missing))
struct TransactionFormAmountSectionViewSnapshotTests {
    // MARK: - Empty

    @Test
    func transactionFormAmountSectionView_empty_light() {
        let view = TransactionFormAmountSectionView(amount: .constant(nil), currencyCode: "USD")
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func transactionFormAmountSectionView_empty_dark() {
        let view = TransactionFormAmountSectionView(amount: .constant(nil), currencyCode: "USD")
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Populated

    @Test
    func transactionFormAmountSectionView_populated_light() {
        let view = TransactionFormAmountSectionView(amount: .constant(1234.56), currencyCode: "USD")
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func transactionFormAmountSectionView_populated_dark() {
        let view = TransactionFormAmountSectionView(amount: .constant(1234.56), currencyCode: "USD")
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }
}
