@testable import BudgetTracker
import Foundation
import Testing

struct RootViewModelTests {
    let categoriesProvider: MockCategoriesProvider
    let appSettings: InMemoryAppSettings
    let sut: RootViewModel

    init() {
        categoriesProvider = MockCategoriesProvider()
        appSettings = InMemoryAppSettings()
        sut = RootViewModel(
            appDependencies: AppDependencies(
                transactionsProvider: MockTransactionsProvider(),
                categoriesProvider: categoriesProvider,
                appSettings: appSettings
            )
        )
    }

    // MARK: - runAppSetup()

    @Test
    func runAppSetup_seedsCategories_onFirstRun() async {
        await sut.runAppSetup()

        #expect(categoriesProvider.addCategoriesCallCount == 1)
    }

    @Test
    func runAppSetup_doesNotSeedCategories_whenAlreadyRun() async {
        appSettings.didSeedCategories = true

        await sut.runAppSetup()

        #expect(categoriesProvider.addCategoriesCallCount == 0)
    }

    @Test
    func runAppSetup_marksFirstRunComplete_afterSeeding() async {
        await sut.runAppSetup()

        #expect(appSettings.didSeedCategories)
    }

    @Test
    func runAppSetup_categoriesAlreadyStored_marksSeededAndSucceeds() async {
        categoriesProvider.stubbedCategories = Category.all

        await sut.runAppSetup()

        #expect(sut.state == .idle)
        #expect(appSettings.didSeedCategories)
        #expect(categoriesProvider.stubbedCategories == Category.all)
    }

    @Test
    func runAppSetup_seedFailsWithOtherError_setsErrorState() async {
        categoriesProvider.stubbedError = NSError(domain: "test", code: 0)

        await sut.runAppSetup()

        #expect(sut.state == .error)
        #expect(!appSettings.didSeedCategories)
    }

    @Test
    func runAppSetup_setsIsLoadingFalse_whenComplete() async {
        await sut.runAppSetup()

        #expect(sut.state != .loading)
    }
}
