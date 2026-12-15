@testable import BudgetTracker
import SnapshotTesting
import SwiftUI
import Testing

@Suite(.snapshots(record: .missing))
struct TransactionFormVendorSectionViewSnapshotTests {
    // MARK: - Loading

    @Test
    func transactionFormVendorSectionView_loading_light() {
        let view = TransactionFormVendorSectionView(vendor: .constant(""), suggestedVendors: [], isLoading: true)
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func transactionFormVendorSectionView_loading_dark() {
        let view = TransactionFormVendorSectionView(vendor: .constant(""), suggestedVendors: [], isLoading: true)
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - No suggestions

    @Test
    func transactionFormVendorSectionView_noSuggestions_light() {
        let view = TransactionFormVendorSectionView(vendor: .constant(""), suggestedVendors: [], isLoading: false)
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func transactionFormVendorSectionView_noSuggestions_dark() {
        let view = TransactionFormVendorSectionView(vendor: .constant(""), suggestedVendors: [], isLoading: false)
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Suggestions, one selected

    @Test
    func transactionFormVendorSectionView_withSuggestionsOneSelected_light() {
        let view = TransactionFormVendorSectionView(
            vendor: .constant("Whole Foods"),
            suggestedVendors: ["Whole Foods", "Uber", "Netflix"],
            isLoading: false
        )
        .frame(width: 350, height: 160)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func transactionFormVendorSectionView_withSuggestionsOneSelected_dark() {
        let view = TransactionFormVendorSectionView(
            vendor: .constant("Whole Foods"),
            suggestedVendors: ["Whole Foods", "Uber", "Netflix"],
            isLoading: false
        )
        .frame(width: 350, height: 160)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }
}
