import Foundation

/// A single transaction, seeded from the tapped row so it renders immediately, then kept live
/// via the provider streams.
@Observable
final class TransactionDetailViewModel {
    let transactionId: String

    private let seededCategory: Category
    private let transactionsProvider: any TransactionsProviderProtocol
    private let categoriesProvider: any CategoriesProviderProtocol
    private let appSettings: any AppSettingsProtocol
    private let router: AppRouter

    private var transactionsObserverTask: Task<Void, Never>?
    private var categoriesObserverTask: Task<Void, Never>?
    private var deleteTask: Task<Void, Never>?
    private var transactionStreamUUID: UUID?
    private var categoryStreamUUID: UUID?
    private(set) var transactionsState: DataState<Transaction>
    private(set) var categoriesState: DataState<Category> = .init()

    private(set) var isDeleting = false
    var showDeleteErrorAlert = false
    /// The tab this screen was on when Delete was tapped, so the pop after deleting targets this
    /// screen's own stack even if the user switches tabs while the delete is in flight.
    private var deletionTab: Tab?
    /// Held while (and after) deleting: the delete makes the stream emit `[]` before the pop
    /// completes, and without this the screen would flash "not found" on its way out.
    private var pendingDeletion: Transaction?

    /// `nil` only once a successful fetch no longer finds the transaction. Failed refreshes keep
    /// the last-known (or seeded) value, since emissions carry last-known data.
    var transaction: Transaction? {
        pendingDeletion ?? transactionsState.data.first
    }

    /// Resolved from the categories stream so it follows a change of `categoryId`. Until
    /// categories load, the seed is used if it still matches.
    var category: Category {
        guard let transaction else { return seededCategory }
        if let category = categoriesState.data.first(where: { $0.id == transaction.categoryId }) {
            return category
        }
        if seededCategory.id == transaction.categoryId {
            return seededCategory
        }
        return .unknown
    }

    var currency: String {
        appSettings.currency
    }

    init(
        transaction: Transaction,
        category: Category,
        transactionsProvider: any TransactionsProviderProtocol,
        categoriesProvider: any CategoriesProviderProtocol,
        appSettings: any AppSettingsProtocol,
        router: AppRouter
    ) {
        self.transactionId = transaction.id
        self.seededCategory = category
        self.transactionsState = DataState(loadingState: .idle, data: [transaction])
        self.transactionsProvider = transactionsProvider
        self.categoriesProvider = categoriesProvider
        self.appSettings = appSettings
        self.router = router
    }

    /// Provider streams never finish, so cancel the observers to terminate them and let the
    /// provider deregister them. See "Stream cleanup" in docs/ARCHITECTURE.md.
    isolated deinit {
        transactionsObserverTask?.cancel()
        categoriesObserverTask?.cancel()
        deleteTask?.cancel()
    }

    /// Opens the transaction form in edit mode for what the screen currently shows.
    func editTapped() {
        guard let transaction, !isDeleting else { return }
        router.presentedSheet = .editTransaction(transaction, category)
    }

    var deleteConfirmationMessage: String {
        guard let transaction else { return "" }
        let amount = transaction.amount.formatted(.currency(code: currency))
        // "%1$@ at %2$@ will be removed…" — positional so translations can reorder amount and vendor.
        return String(format: String(localized: "screen.transactionDetail.delete.confirm.message"), amount, transaction.vendor)
    }

    /// Asks for confirmation through the shared confirmation sheet; confirming starts the delete.
    func deleteTapped() {
        guard transaction != nil, !isDeleting else { return }
        deletionTab = router.selectedTab
        router.presentConfirmation(ConfirmationRequest(
            title: String(localized: "screen.transactionDetail.delete.confirm.title"),
            message: deleteConfirmationMessage,
            confirmTitle: String(localized: "screen.transactionDetail.delete.confirm.action"),
            confirmSystemImage: "trash",
            role: .destructive,
            onConfirm: { [weak self] in self?.startDelete() }
        ))
    }

    private func startDelete() {
        deleteTask = Task { [weak self] in await self?.confirmDelete() }
    }

    /// Deletes, then pops back. `notFound` counts as success: the transaction is already gone.
    func confirmDelete() async {
        guard let transaction, !isDeleting else { return }
        pendingDeletion = transaction
        isDeleting = true
        defer { isDeleting = false }

        do {
            try await transactionsProvider.deleteTransaction(id: transaction.id)
        } catch ProviderError.notFound {
            // Already deleted elsewhere — fall through to the pop.
        } catch {
            pendingDeletion = nil
            showDeleteErrorAlert = true
            return
        }
        router.pop(tab: deletionTab)
    }

    /// The screen is already showing the seed, so nothing waits on this; it subscribes both
    /// streams for live updates.
    func loadData() async {
        async let transactions: Void = loadTransaction()
        async let categories: Void = loadCategories()
        _ = await (transactions, categories)
    }

    private func loadTransaction() async {
        let streamUUID: UUID
        if let transactionStreamUUID {
            streamUUID = transactionStreamUUID
        } else {
            let (task, uuid) = await setUpTransactionsStreamObserver()
            transactionsObserverTask = task
            transactionStreamUUID = uuid
            streamUUID = uuid
        }

        await transactionsProvider.fetchTransactions(
            uuid: streamUUID,
            filter: TransactionFilter(transactionIds: [transactionId])
        )
    }

    private func loadCategories() async {
        let streamUUID: UUID
        if let categoryStreamUUID {
            streamUUID = categoryStreamUUID
        } else {
            let (task, uuid) = await setUpCategoriesStreamObserver()
            categoriesObserverTask = task
            categoryStreamUUID = uuid
            streamUUID = uuid
        }

        await categoriesProvider.fetchCategories(uuid: streamUUID)
    }
}

// MARK: - Observers

extension TransactionDetailViewModel {
    func setUpTransactionsStreamObserver() async -> (Task<Void, Never>, UUID) {
        transactionsObserverTask?.cancel()
        let (transactionProviderStream, uuid) = await transactionsProvider.transactionsStream()
        let observerTask = Task { [weak self] in
            for await state in transactionProviderStream {
                guard let self else { return }
                // The provider doesn't know about the seed, so a `.loading`/`.error` emission on
                // a fresh stream carries `[]` as its last-known data. Only a settled `.idle`
                // replaces the data; anything else keeps what's shown.
                transactionsState = state.loadingState == .idle
                    ? state
                    : DataState(loadingState: state.loadingState, data: transactionsState.data, error: state.error)
            }
        }

        return (observerTask, uuid)
    }

    func setUpCategoriesStreamObserver() async -> (Task<Void, Never>, UUID) {
        categoriesObserverTask?.cancel()
        let (categoryProviderStream, uuid) = await categoriesProvider.categoriesStream()
        let observerTask = Task { [weak self] in
            for await state in categoryProviderStream {
                self?.categoriesState = state
            }
        }

        return (observerTask, uuid)
    }
}
