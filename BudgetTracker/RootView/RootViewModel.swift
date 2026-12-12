import Foundation

@Observable
final class RootViewModel {
    private(set) var state: LoadingState = .loading
    let appDependencies: AppDependencies
    private var appSettings: any AppSettingsProtocol

    init(appDependencies: AppDependencies) {
        self.appDependencies = appDependencies
        appSettings = appDependencies.appSettings
    }

    func runAppSetup() async {
        state = .loading
        do {
            if !appSettings.didSeedCategories {
                try await seedCategories()
                appSettings.didSeedCategories = true
            }

            if !appSettings.didSetCurrency {
                appSettings.currency = Locale.current.currency?.identifier ?? "USD"
                appSettings.didSetCurrency = true
            }

            state = .idle
        } catch {
            state = .error
        }
    }

    /// `addCategories` is all or nothing, so `.alreadyExists` means an earlier seed fully
    /// committed but the flag wasn't saved (e.g. the app was killed in between). Treat that as
    /// seeded rather than failing setup on every launch.
    private func seedCategories() async throws {
        do {
            try await appDependencies.categoriesProvider.addCategories(Category.all)
        } catch ProviderError.alreadyExists {
            return
        }
    }
}
