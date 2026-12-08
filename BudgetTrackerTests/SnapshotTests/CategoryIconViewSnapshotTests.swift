@testable import BudgetTracker
import SnapshotTesting
import SwiftUI
import Testing

@Suite(.snapshots(record: .missing))
struct CategoryIconViewSnapshotTests {
    @Test
    func categoryIconView_groceries_light() {
        let view = CategoryIconView(category: .groceries)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func categoryIconView_groceries_dark() {
        let view = CategoryIconView(category: .groceries)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Small size

    @Test
    func categoryIconView_groceriesSmall_light() {
        let view = CategoryIconView(category: .groceries, size: .small)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func categoryIconView_groceriesSmall_dark() {
        let view = CategoryIconView(category: .groceries, size: .small)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Large size

    @Test
    func categoryIconView_groceriesLarge_light() {
        let view = CategoryIconView(category: .groceries, size: .large)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func categoryIconView_groceriesLarge_dark() {
        let view = CategoryIconView(category: .groceries, size: .large)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Unknown category

    @Test
    func categoryIconView_unknown_light() {
        let view = CategoryIconView(category: .unknown)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func categoryIconView_unknown_dark() {
        let view = CategoryIconView(category: .unknown)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }
}
