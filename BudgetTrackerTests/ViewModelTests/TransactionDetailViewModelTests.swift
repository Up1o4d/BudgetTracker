@testable import BudgetTracker
import Foundation
import struct SwiftUI.Binding
import struct SwiftUI.NavigationPath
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

    // MARK: - Delete

    @Test
    func deleteTapped_presentsDestructiveConfirmation() throws {
        sut.deleteTapped()

        let request = try #require(presentedConfirmation())
        #expect(request.title == String(localized: "screen.transactionDetail.delete.confirm.title"))
        #expect(request.message == sut.deleteConfirmationMessage)
        #expect(request.role == .destructive)
        #expect(transactionsProvider.deletedTransactionIds.isEmpty)
    }

    @Test
    func deleteTapped_thenConfirm_deletesAndPops() async {
        transactionsProvider.stubbedTransactions = [seed]
        pushDetailOnActivity()

        sut.deleteTapped()
        router.resolveConfirmation(confirmed: true)

        await waitUntil { pathCount(.activity) == 0 }
        #expect(transactionsProvider.deletedTransactionIds == [seed.id])
        #expect(router.presentedSheet == nil)
    }

    @Test
    func deleteTapped_thenCancel_doesNotDelete() async {
        transactionsProvider.stubbedTransactions = [seed]
        pushDetailOnActivity()

        sut.deleteTapped()
        router.resolveConfirmation(confirmed: false)

        #expect(router.presentedSheet == nil)
        #expect(transactionsProvider.deletedTransactionIds.isEmpty)
        #expect(pathCount(.activity) == 1)
        #expect(sut.isDeleting == false)
    }

    @Test
    func confirmDelete_deletesTransactionAndPopsOwnTab() async {
        transactionsProvider.stubbedTransactions = [seed]
        pushDetailOnActivity()

        sut.deleteTapped()
        await sut.confirmDelete()

        #expect(transactionsProvider.deletedTransactionIds == [seed.id])
        #expect(pathCount(.activity) == 0)
        #expect(sut.isDeleting == false)
    }

    @Test
    func confirmDelete_tabSwitchedAfterTap_popsTabFromTapTime() async {
        transactionsProvider.stubbedTransactions = [seed]
        pushDetailOnActivity()
        router.push(AppRoute.transactionDetail(transaction: seed, category: .groceries), on: .home)

        sut.deleteTapped()
        router.selectedTabBinding.wrappedValue = .home
        await sut.confirmDelete()

        #expect(pathCount(.activity) == 0)
        #expect(pathCount(.home) == 1)
    }

    @Test
    func confirmDelete_keepsShowingTransactionAfterStreamEmitsEmpty() async {
        transactionsProvider.stubbedTransactions = [seed]
        await sut.loadData()
        await waitUntil { sut.transactionsState.data == [seed] }

        sut.deleteTapped()
        await sut.confirmDelete()
        await waitUntil { sut.transactionsState.data.isEmpty }

        #expect(sut.transaction == seed)
    }

    @Test
    func confirmDelete_notFound_stillPops() async {
        pushDetailOnActivity()

        sut.deleteTapped()
        await sut.confirmDelete()

        #expect(transactionsProvider.deletedTransactionIds.isEmpty)
        #expect(pathCount(.activity) == 0)
        #expect(sut.showDeleteErrorAlert == false)
    }

    @Test
    func confirmDelete_failure_showsAlertAndStays() async {
        transactionsProvider.stubbedTransactions = [seed]
        transactionsProvider.stubbedError = NSError(domain: "test", code: 0)
        pushDetailOnActivity()

        sut.deleteTapped()
        await sut.confirmDelete()

        #expect(sut.showDeleteErrorAlert)
        #expect(pathCount(.activity) == 1)
        #expect(sut.transaction == seed)
        #expect(sut.isDeleting == false)
    }

    @Test
    func deleteConfirmationMessage_includesAmountAndVendor() {
        let amount = seed.amount.formatted(.currency(code: sut.currency))

        #expect(sut.deleteConfirmationMessage.contains(amount))
        #expect(sut.deleteConfirmationMessage.contains(seed.vendor))
    }

    private func pushDetailOnActivity() {
        router.selectedTabBinding.wrappedValue = .activity
        router.push(AppRoute.transactionDetail(transaction: seed, category: .groceries), on: .activity)
    }

    private func presentedConfirmation() -> ConfirmationRequest? {
        guard case let .confirmation(request) = router.presentedSheet else { return nil }
        return request
    }

    private func pathCount(_ tab: Tab) -> Int {
        router.navigationPathBinding(for: tab).wrappedValue.count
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
