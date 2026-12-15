@testable import BudgetTracker
import Foundation
import Testing

struct TransactionDetailViewModelTests {
    let transactionsProvider: MockTransactionsProvider
    let categoriesProvider: MockCategoriesProvider
    let router: AppRouter
    let seed: Transaction
    let sut: TransactionDetailViewModel

    init() {
        transactionsProvider = MockTransactionsProvider()
        categoriesProvider = MockCategoriesProvider()
        router = AppRouter()
        seed = Transaction(id: "1", amount: 10, vendor: "Whole Foods", categoryId: Category.groceries.id, date: .now)
        sut = TransactionDetailViewModel(
            transaction: seed,
            category: .groceries,
            transactionsProvider: transactionsProvider,
            categoriesProvider: categoriesProvider,
            appSettings: InMemoryAppSettings(),
            router: router
        )
    }

    // MARK: - Initial state

    @Test
    func initialState_showsSeedWithoutLoading() {
        #expect(sut.transaction == seed)
        #expect(sut.category == .groceries)
        #expect(sut.transactionsState.loadingState == .idle)
    }

    @Test
    func initialState_categoryIsUnknownWhenSeedDoesNotMatch() {
        let viewModel = TransactionDetailViewModel(
            transaction: seed,
            category: .dining,
            transactionsProvider: transactionsProvider,
            categoriesProvider: categoriesProvider,
            appSettings: InMemoryAppSettings(),
            router: router
        )

        #expect(viewModel.category == .unknown)
    }

    // MARK: - loadData() happy path

    @Test
    func loadData_fetchesWithTransactionIdFilter() async throws {
        await sut.loadData()

        let filter = try #require(transactionsProvider.lastFilter)
        #expect(filter.transactionIds == [seed.id])
        #expect(filter.categoryIds == nil)
        #expect(filter.dateRange == nil)
        #expect(filter.vendorSubstring == nil)
    }

    @Test
    func loadData_replacesSeedWithFetchedTransaction() async {
        let fetched = Transaction(id: seed.id, amount: 25, vendor: "Whole Foods Market", categoryId: Category.groceries.id, date: seed.date)
        transactionsProvider.stubbedTransactions = [
            fetched,
            Transaction(id: "2", amount: 99, vendor: "Other", categoryId: Category.dining.id, date: .now),
        ]

        await sut.loadData()
        await waitUntil { sut.transaction == fetched }
        #expect(sut.transaction == fetched)
    }

    @Test
    func loadData_resolvesCategoryFromCategoriesProvider() async {
        let renamedGroceries = Category(id: Category.groceries.id, name: "Food", symbolName: "cart", colorHex: "#000000")
        transactionsProvider.stubbedTransactions = [seed]
        categoriesProvider.stubbedCategories = [renamedGroceries]

        await sut.loadData()
        await waitUntil { sut.category == renamedGroceries }
        #expect(sut.category == renamedGroceries)
    }

    @Test
    func loadData_transactionNotFoundIsNil() async {
        await sut.loadData()
        await waitUntil { sut.transaction == nil }
        #expect(sut.transaction == nil)
    }

    // MARK: - loadData() error path

    @Test
    func loadData_errorKeepsSeed() async {
        transactionsProvider.stubbedError = NSError(domain: "test", code: 1)

        await sut.loadData()
        await waitUntil { sut.transactionsState.loadingState == .error }
        #expect(sut.transaction == seed)
        #expect(sut.category == .groceries)
    }

    // MARK: - Live updates

    @Test
    func updateTransaction_updatesTransactionWithoutRefetch() async throws {
        transactionsProvider.stubbedTransactions = [seed]
        await sut.loadData()

        let updated = Transaction(id: seed.id, amount: 42, vendor: seed.vendor, categoryId: seed.categoryId, date: seed.date)
        try await transactionsProvider.updateTransaction(updated)

        await waitUntil { sut.transaction == updated }
        #expect(sut.transaction == updated)
        #expect(transactionsProvider.fetchTransactionsCallCount == 1)
    }

    @Test
    func addTransactions_otherIdIsIgnored() async throws {
        transactionsProvider.stubbedTransactions = [seed]
        await sut.loadData()
        await waitUntil { sut.transactionsState.data == [seed] }

        let other = Transaction(id: "2", amount: 99, vendor: "Other", categoryId: Category.dining.id, date: .now)
        try await transactionsProvider.addTransactions([other])
        let updated = Transaction(id: seed.id, amount: 42, vendor: seed.vendor, categoryId: seed.categoryId, date: seed.date)
        try await transactionsProvider.updateTransaction(updated)

        await waitUntil { sut.transaction == updated }
        #expect(sut.transactionsState.data == [updated])
    }

    @Test
    func updateTransaction_changedCategoryIdUpdatesCategory() async throws {
        transactionsProvider.stubbedTransactions = [seed]
        categoriesProvider.stubbedCategories = Category.all
        await sut.loadData()
        await waitUntil { sut.categoriesState.data == Category.all }

        let recategorized = Transaction(id: seed.id, amount: seed.amount, vendor: seed.vendor, categoryId: Category.dining.id, date: seed.date)
        try await transactionsProvider.updateTransaction(recategorized)

        await waitUntil { sut.category == .dining }
        #expect(sut.category == .dining)
    }

    @Test
    func updateTransaction_categoryIdMissingFromCategoriesFallsBackToUnknown() async throws {
        transactionsProvider.stubbedTransactions = [seed]
        categoriesProvider.stubbedCategories = Category.all
        await sut.loadData()
        await waitUntil { sut.categoriesState.data == Category.all }

        let orphaned = Transaction(id: seed.id, amount: seed.amount, vendor: seed.vendor, categoryId: "missing", date: seed.date)
        try await transactionsProvider.updateTransaction(orphaned)

        await waitUntil { sut.transaction == orphaned }
        #expect(sut.category == .unknown)
    }

    // MARK: - editTapped()

    @Test
    func editTapped_presentsEditTransactionSheet() {
        sut.editTapped()

        #expect(router.presentedSheet == .editTransaction(seed, .groceries))
    }

    @Test
    func editTapped_presentsLatestTransaction() async throws {
        transactionsProvider.stubbedTransactions = [seed]
        await sut.loadData()
        let updated = Transaction(id: seed.id, amount: 42, vendor: seed.vendor, categoryId: seed.categoryId, date: seed.date)
        try await transactionsProvider.updateTransaction(updated)
        await waitUntil { sut.transaction == updated }

        sut.editTapped()

        #expect(router.presentedSheet == .editTransaction(updated, .groceries))
    }

    @Test
    func editTapped_transactionMissing_doesNothing() async {
        await sut.loadData()
        await waitUntil { sut.transaction == nil }

        sut.editTapped()

        #expect(router.presentedSheet == nil)
    }

    // MARK: - deinit

    @Test
    func deinit_terminatesBothStreams() async {
        var viewModel: TransactionDetailViewModel? = TransactionDetailViewModel(
            transaction: seed,
            category: .groceries,
            transactionsProvider: transactionsProvider,
            categoriesProvider: categoriesProvider,
            appSettings: InMemoryAppSettings(),
            router: router
        )
        await viewModel?.loadData()
        #expect(transactionsProvider.activeStreamCount == 1)
        #expect(categoriesProvider.activeStreamCount == 1)

        viewModel = nil

        await waitUntil { transactionsProvider.activeStreamCount == 0 && categoriesProvider.activeStreamCount == 0 }
        #expect(transactionsProvider.activeStreamCount == 0)
        #expect(categoriesProvider.activeStreamCount == 0)
    }
}
