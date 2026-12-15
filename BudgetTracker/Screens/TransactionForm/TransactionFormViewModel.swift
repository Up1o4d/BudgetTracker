import Foundation

/// Backs the transaction form sheet, which both creates a transaction (`.add`) and edits an
/// existing one (`.edit`).
@Observable
final class TransactionFormViewModel {
    enum Mode: Equatable {
        case add
        /// The category is the one the caller already shows for the transaction, so the form can
        /// preselect it before categories load.
        case edit(Transaction, Category)
    }

    let mode: Mode

    private let transactionsProvider: any TransactionsProviderProtocol
    private let categoriesProvider: any CategoriesProviderProtocol
    private let appSettings: any AppSettingsProtocol

    private var transactionsObserverTask: Task<Void, Never>?
    private var categoriesObserverTask: Task<Void, Never>?
    private var transactionStreamUUID: UUID?
    private var categoryStreamUUID: UUID?

    var transactionsState: DataState<Transaction> = .init()
    var categoriesState: DataState<Category> = .init()

    var amount: Decimal?
    var vendor: String = ""
    var selectedCategory: Category?
    var date: Date = .now

    private(set) var isSaving: Bool = false
    var showErrorAlert: Bool = false

    private let onSaved: (() -> Void)?

    init(
        mode: Mode = .add,
        transactionsProvider: any TransactionsProviderProtocol,
        categoriesProvider: any CategoriesProviderProtocol,
        appSettings: any AppSettingsProtocol,
        onSaved: (() -> Void)? = nil
    ) {
        self.transactionsProvider = transactionsProvider
        self.categoriesProvider = categoriesProvider
        self.appSettings = appSettings
        self.onSaved = onSaved
        self.mode = mode

        if case let .edit(transaction, category) = mode {
            amount = transaction.amount
            vendor = transaction.vendor
            selectedCategory = category
            date = transaction.date
        }
    }

    /// Provider streams never finish, so cancel the observers to terminate them and let the
    /// provider deregister them. See "Stream cleanup" in docs/ARCHITECTURE.md.
    isolated deinit {
        transactionsObserverTask?.cancel()
        categoriesObserverTask?.cancel()
    }
}

// MARK: - Form state

extension TransactionFormViewModel {
    var isFormValid: Bool {
        !trimmedVendor.isEmpty && amount != nil && selectedCategory != nil
    }

    /// Always `true` when adding. When editing, `true` once any field differs from the original.
    var hasChanges: Bool {
        guard case let .edit(original, _) = mode else { return true }
        return trimmedVendor != original.vendor
            || amount != original.amount
            || selectedCategory?.id != original.categoryId
            || date != original.date
    }

    var canSave: Bool {
        isFormValid && hasChanges && !isSaving
    }

    var title: LocalizedStringResource {
        switch mode {
        case .add: "screen.transactionForm.title"
        case .edit: "screen.transactionForm.title.edit"
        }
    }

    var saveButtonTitle: LocalizedStringResource {
        switch mode {
        case .add: "screen.transactionForm.save"
        case .edit: "screen.transactionForm.saveChanges"
        }
    }

    private var trimmedVendor: String {
        vendor.trimmingCharacters(in: .whitespaces)
    }

    var suggestedVendors: [String] {
        var vendorSet: Set<String> = []
        let vendorList = transactionsState.data
            .map { $0.vendor }
            .filter {
                guard !vendorSet.contains($0) else { return false }
                vendorSet.insert($0)
                return true
            }
        return Array(vendorList.prefix(6))
    }

    var quickDateOptions: [QuickDateOption] {
        (0 ... 2).map { offset in QuickDateOption(daysAgo: offset) }
    }

    var currencyCode: String {
        appSettings.currency
    }
}

// MARK: - Saving

extension TransactionFormViewModel {
    func save() {
        guard let amount = amount, let selectedCategory = selectedCategory, isFormValid else { return }
        let id: String
        switch mode {
        case .add: id = UUID().uuidString
        case let .edit(original, _): id = original.id
        }
        let transaction = Transaction(
            id: id,
            amount: amount,
            vendor: trimmedVendor,
            categoryId: selectedCategory.id,
            date: date
        )

        Task {
            isSaving = true
            do {
                switch mode {
                case .add:
                    try await transactionsProvider.addTransactions([transaction])
                case .edit:
                    try await transactionsProvider.updateTransaction(transaction)
                }
                onSaved?()
            } catch {
                showErrorAlert = true
            }
            isSaving = false
        }
    }
}

// MARK: - Loading

extension TransactionFormViewModel {
    @discardableResult
    func loadTransactions() async -> Result<[Transaction], Error> {
        var streamUUID: UUID
        if let transactionStreamUUID {
            streamUUID = transactionStreamUUID
        } else {
            let (task, uuid) = await setUpTransactionsStreamObserver()
            transactionsObserverTask = task
            transactionStreamUUID = uuid
            streamUUID = uuid
        }

        return await transactionsProvider.fetchTransactions(uuid: streamUUID, filter: TransactionFilter())
    }

    @discardableResult
    func loadCategories() async -> Result<[Category], Error> {
        var streamUUID: UUID
        if let categoryStreamUUID {
            streamUUID = categoryStreamUUID
        } else {
            let (task, uuid) = await setUpCategoriesStreamObserver()
            categoriesObserverTask = task
            categoryStreamUUID = uuid
            streamUUID = uuid
        }

        return await categoriesProvider.fetchCategories(uuid: streamUUID)
    }
}

// MARK: - Stream observers

extension TransactionFormViewModel {
    func setUpTransactionsStreamObserver() async -> (Task<Void, Never>, UUID) {
        transactionsObserverTask?.cancel()
        let (transactionProviderStream, uuid) = await transactionsProvider.transactionsStream()
        let observerTask = Task { [weak self] in
            guard let self = self else { return }
            for await state in transactionProviderStream {
                if self.isSaving && state.loadingState == .loading { continue }
                self.transactionsState = state
            }
        }

        return (observerTask, uuid)
    }

    func setUpCategoriesStreamObserver() async -> (Task<Void, Never>, UUID) {
        categoriesObserverTask?.cancel()
        let (categoryProviderStream, uuid) = await categoriesProvider.categoriesStream()
        let observerTask = Task { [weak self] in
            for await state in categoryProviderStream {
                guard let self else { return }
                categoriesState = state
                // Chips match the selection by whole-value equality, so swap in the stored copy
                // if the selected category was renamed or recolored since it was handed to us.
                if let selected = selectedCategory,
                   let stored = state.data.first(where: { $0.id == selected.id }),
                   stored != selected {
                    selectedCategory = stored
                }
            }
        }

        return (observerTask, uuid)
    }
}
