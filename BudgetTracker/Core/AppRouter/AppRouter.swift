import SwiftUI

enum AppSheet: Identifiable, Hashable {
    case addTransaction
    case editBudget
    case editTransaction(Transaction, Category)
    case confirmation(ConfirmationRequest)

    var id: Self { self }
}

/// Push destinations. Resolved by `navigationDestination(for: AppRoute.self)` in `RootView`.
enum AppRoute: Hashable {
    case monthCategorySpending(month: MonthYear, category: Category)
    case transactionDetail(transaction: Transaction, category: Category)
}

@Observable
final class AppRouter {
    var presentedSheet: AppSheet? = nil
    private(set) var selectedTab: Tab = .home
    private var paths: [Tab: NavigationPath] = [:]

    var selectedTabBinding: Binding<Tab> {
        Binding(
            get: { self.selectedTab },
            set: { self.selectedTab = $0 }
        )
    }

    func push<Route: Hashable>(_ route: Route, on tab: Tab? = nil) {
        let key = tab ?? selectedTab
        paths[key, default: NavigationPath()].append(route)
    }

    func pop(tab: Tab? = nil) {
        let key = tab ?? selectedTab
        guard let path = paths[key], !path.isEmpty else { return }
        paths[key]?.removeLast()
    }

    func popToRoot(tab: Tab? = nil) {
        paths[tab ?? selectedTab] = NavigationPath()
    }

    func navigationPathBinding(for tab: Tab) -> Binding<NavigationPath> {
        Binding(
            get: { self.paths[tab, default: NavigationPath()] },
            set: { self.paths[tab] = $0 }
        )
    }

    var presentedSheetBinding: Binding<AppSheet?> {
        Binding(
            get: { self.presentedSheet },
            set: { newValue in
                // An interactive dismiss (swipe-down) of a confirmation counts as cancel.
                if newValue == nil, case .confirmation = self.presentedSheet {
                    self.resolveConfirmation(confirmed: false)
                } else {
                    self.presentedSheet = newValue
                }
            }
        )
    }

    // MARK: - Confirmation

    /// Presents `request` as the confirmation sheet. Uses the single sheet slot, so it can't be
    /// shown on top of another sheet.
    func presentConfirmation(_ request: ConfirmationRequest) {
        presentedSheet = .confirmation(request)
    }

    /// Dismisses the presented confirmation, then calls its `onConfirm` or `onCancel`.
    /// Does nothing if no confirmation is presented, so repeated calls fire at most once.
    func resolveConfirmation(confirmed: Bool) {
        guard case let .confirmation(request) = presentedSheet else { return }
        presentedSheet = nil
        if confirmed {
            request.onConfirm()
        } else {
            request.onCancel()
        }
    }
}
