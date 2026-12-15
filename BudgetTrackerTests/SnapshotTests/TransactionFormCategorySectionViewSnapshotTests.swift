@testable import BudgetTracker
import SnapshotTesting
import SwiftUI
import Testing

@Suite(.snapshots(record: .missing))
struct TransactionFormCategorySectionViewSnapshotTests {
    // MARK: - Loading

    @Test
    func transactionFormCategorySectionView_loading_light() {
        let view = TransactionFormCategorySectionView(categories: [], selectedCategory: .constant(nil), isLoading: true)
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func transactionFormCategorySectionView_loading_dark() {
        let view = TransactionFormCategorySectionView(categories: [], selectedCategory: .constant(nil), isLoading: true)
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Populated, unselected

    @Test
    func transactionFormCategorySectionView_populatedUnselected_light() {
        let view = TransactionFormCategorySectionView(categories: Category.all, selectedCategory: .constant(nil), isLoading: false)
            .frame(width: 350, height: 260)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func transactionFormCategorySectionView_populatedUnselected_dark() {
        let view = TransactionFormCategorySectionView(categories: Category.all, selectedCategory: .constant(nil), isLoading: false)
            .frame(width: 350, height: 260)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Populated, selected

    @Test
    func transactionFormCategorySectionView_populatedSelected_light() {
        let view = TransactionFormCategorySectionView(categories: Category.all, selectedCategory: .constant(.groceries), isLoading: false)
            .frame(width: 350, height: 260)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func transactionFormCategorySectionView_populatedSelected_dark() {
        let view = TransactionFormCategorySectionView(categories: Category.all, selectedCategory: .constant(.groceries), isLoading: false)
            .frame(width: 350, height: 260)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }
}
