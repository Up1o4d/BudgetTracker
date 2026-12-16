import Foundation
import SwiftData

actor SwiftDataTransactionsProvider: TransactionsProviderProtocol {
    private let modelContainer: ModelContainer
    private lazy var modelContext: ModelContext = .init(modelContainer)

    private let registry = DataStreamRegistry<Transaction>()

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func transactionsStream() async -> (AsyncStream<DataState<Transaction>>, UUID) {
        await registry.makeStream()
    }

    @discardableResult
    func fetchTransactions(uuid: UUID, filter: TransactionFilter) async -> Result<[Transaction], Error> {
        let settled = await registry.fetch(uuid: uuid) { [weak self] in
            guard let self else { throw ProviderError.unknown }
            return try await self.fetchFiltered(filter)
        }

        return settled.loadingState == .error
            ? .failure(settled.error ?? ProviderError.unknown)
            : .success(settled.data)
    }

    func addTransactions(_ newTransactions: [Transaction]) async throws {
        // Validate the whole batch before inserting anything. The explicit lookup is required:
        // `@Attribute(.unique)` would otherwise turn an insert with a stored id into a silent upsert.
        if let duplicateId = newTransactions.firstDuplicateId {
            throw ProviderError.alreadyExists(id: duplicateId)
        }
        if let existing = try fetchStored(ids: newTransactions.map(\.id), limit: 1).first {
            throw ProviderError.alreadyExists(id: existing.id)
        }

        for newTransaction in newTransactions {
            modelContext.insert(StoredTransaction(transaction: newTransaction))
        }

        try modelContext.save()

        // The provider is the sole writer, so every write path (add, update, and any future
        // delete) must re-emit the registered streams here, or observers go stale.
        await registry.refetchAll()
    }

    func updateTransaction(_ transaction: Transaction) async throws {
        guard let stored = try fetchStored(ids: [transaction.id], limit: 1).first else {
            throw ProviderError.notFound(id: transaction.id)
        }

        stored.amount = transaction.amount
        stored.vendor = transaction.vendor
        stored.categoryId = transaction.categoryId
        stored.date = transaction.date
        try modelContext.save()

        await registry.refetchAll()
    }

    func deleteTransaction(id: String) async throws {
        guard let stored = try fetchStored(ids: [id], limit: 1).first else {
            throw ProviderError.notFound(id: id)
        }

        modelContext.delete(stored)
        try modelContext.save()

        await registry.refetchAll()
    }

    private func fetchStored(ids: [String], limit: Int? = nil) throws -> [StoredTransaction] {
        var descriptor = FetchDescriptor<StoredTransaction>(
            predicate: #Predicate { ids.contains($0.id) }
        )
        descriptor.fetchLimit = limit
        return try modelContext.fetch(descriptor)
    }

    private func fetchFiltered(_ filter: TransactionFilter) throws -> [Transaction] {
        let categoryIds = filter.categoryIds.map(Array.init) ?? []
        let filterByCategory = filter.categoryIds != nil
        let transactionIds = filter.transactionIds.map(Array.init) ?? []
        let filterById = filter.transactionIds != nil
        let startDate = filter.dateRange?.lowerBound ?? .distantPast
        let endDate = filter.dateRange?.upperBound ?? .distantFuture
        let filterByDate = filter.dateRange != nil
        let vendorSubstring = filter.vendorSubstring ?? ""
        let filterByVendor = !(filter.vendorSubstring?.isEmpty ?? true)

        let predicate = #Predicate<StoredTransaction> { tx in
            (!filterByCategory || categoryIds.contains(tx.categoryId)) &&
                (!filterById || transactionIds.contains(tx.id)) &&
                (!filterByDate || (tx.date >= startDate && tx.date <= endDate)) &&
                (!filterByVendor || tx.vendor.localizedStandardContains(vendorSubstring))
        }

        let descriptor = FetchDescriptor<StoredTransaction>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )

        return try modelContext.fetch(descriptor).map { $0.asTransaction }
    }
}
