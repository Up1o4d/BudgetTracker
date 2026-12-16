@testable import BudgetTracker
import SnapshotTesting
import SwiftUI
import Testing

@Suite(.snapshots(record: .missing))
struct DestructiveButtonStyleSnapshotTests {
    // MARK: - Enabled

    @Test
    func destructiveButtonStyle_enabled_light() {
        let view = Button(role: .destructive) {} label: { Label("Delete transaction", systemImage: "trash") }
            .buttonStyle(DestructiveButtonStyle())
            .frame(width: 200)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func destructiveButtonStyle_enabled_dark() {
        let view = Button(role: .destructive) {} label: { Label("Delete transaction", systemImage: "trash") }
            .buttonStyle(DestructiveButtonStyle())
            .frame(width: 200)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Full width

    @Test
    func destructiveButtonStyle_fullWidth_light() {
        let view = Button(role: .destructive) {} label: { Label("Delete transaction", systemImage: "trash") }
            .buttonStyle(DestructiveButtonStyle(isFullWidth: true))
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func destructiveButtonStyle_fullWidth_dark() {
        let view = Button(role: .destructive) {} label: { Label("Delete transaction", systemImage: "trash") }
            .buttonStyle(DestructiveButtonStyle(isFullWidth: true))
            .frame(width: 350)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Disabled

    @Test
    func destructiveButtonStyle_disabled_light() {
        let view = Button(role: .destructive) {} label: { Label("Delete transaction", systemImage: "trash") }
            .buttonStyle(DestructiveButtonStyle())
            .disabled(true)
            .frame(width: 200)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func destructiveButtonStyle_disabled_dark() {
        let view = Button(role: .destructive) {} label: { Label("Delete transaction", systemImage: "trash") }
            .buttonStyle(DestructiveButtonStyle())
            .disabled(true)
            .frame(width: 200)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }

    // MARK: - Loading

    @Test
    func destructiveButtonStyle_loading_light() {
        let view = Button(role: .destructive) {} label: { Label("Delete transaction", systemImage: "trash") }
            .buttonStyle(DestructiveButtonStyle(isFullWidth: true, isLoading: true))
            .disabled(true)
            .frame(width: 300)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .light)))
    }

    @Test
    func destructiveButtonStyle_loading_dark() {
        let view = Button(role: .destructive) {} label: { Label("Delete transaction", systemImage: "trash") }
            .buttonStyle(DestructiveButtonStyle(isFullWidth: true, isLoading: true))
            .disabled(true)
            .frame(width: 300)
        assertSnapshot(of: view, as: .image(traits: .init(userInterfaceStyle: .dark)))
    }
}
