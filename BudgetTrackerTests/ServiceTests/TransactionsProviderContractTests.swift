@testable import BudgetTracker
import Foundation
import SwiftData
import Testing

/// Contract tests for `TransactionsProviderProtocol`, run against every production provider so
/// the observable behavior stays identical between them. Two halves:
/// - Stream contract (`transactionsStream()` / `fetchTransactions(uuid:filter:)`): the stream is
///   a silent channel until the first `fetchTransactions` sets a filter and pushes content; every
///   subsequent write re-emits per stream using that stream's *stored* filter; and a stale
///   in-flight fetch is superseded per uuid. Providers are free to interleave interim `.loading`
///   emissions before a settled state (`InMemoryTransactionsProvider` does, to simulate a slow
///   refetch) — tests use `nextSettled()` wherever they want "the next real result" so they stay
///   valid regardless of how many interim states precede it.
/// - Write contract: `addTransactions(_:)` is create-only and all or nothing — an id that is
///   already stored, or repeated within the batch, throws `ProviderError.alreadyExists` and writes
///   nothing. `updateTransaction(_:)` replaces an existing transaction in place, throws
///   `ProviderError.notFound` for an unknown id, and re-emits like any other write.
///   `deleteTransaction(id:)` removes an existing transaction, throws `ProviderError.notFound`
///   for an unknown id, re-emits, and frees the id for a later add.
struct TransactionsProviderContractTests {
    enum ProviderKind: String, CaseIterable {
        case swiftData
        case inMemory
    }

    private func makeProvider(_ kind: ProviderKind) throws -> any TransactionsProviderProtocol {
        switch kind {
        case .swiftData:
            let container = try ModelContainer(
                for: StoredTransaction.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true)
            )
            return SwiftDataTransactionsProvider(modelContainer: container)
        case .inMemory:
            return InMemoryTransactionsProvider(simulatedLatency: {})
        }
    }

    private func uniqueVendor(_ label: String) -> String {
        "\(label)-\(UUID().uuidString)"
    }

    private func fetch(_ provider: any TransactionsProviderProtocol, filter: TransactionFilter) async throws -> [Transaction] {
        let (stream, uuid) = await provider.transactionsStream()
        defer { withExtendedLifetime(stream) {} }
        return try await provider.fetchTransactions(uuid: uuid, filter: filter).get()
    }

    // MARK: - write-driven re-emit uses the stored filter

    @Test(arguments: ProviderKind.allCases)
    func fetchTransactions_thenWrite_reEmitsStoredFilterScopeIncludingNewRow(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")
        // The category component proves scoping; the unique-vendor component isolates from the
        // in-memory provider's seed data (which contains many groceries rows).
        let filter = TransactionFilter(categoryIds: [Category.groceries.id], vendorSubstring: vendor)

        let grocery1 = Transaction(id: UUID().uuidString, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        let dining1 = Transaction(id: UUID().uuidString, amount: 20, vendor: vendor, categoryId: Category.dining.id, date: .now)
        try await provider.addTransactions([grocery1, dining1])

        let (stream, uuid) = await provider.transactionsStream()
        var iterator = stream.makeAsyncIterator()

        // fetch is the filter setter and the first content trigger.
        _ = await provider.fetchTransactions(uuid: uuid, filter: filter)
        let initial = try #require(await iterator.nextSettled())
        #expect(initial.data == [grocery1]) // dining excluded by category, seed excluded by vendor

        let grocery2 = Transaction(id: UUID().uuidString, amount: 30, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        let dining2 = Transaction(id: UUID().uuidString, amount: 40, vendor: vendor, categoryId: Category.dining.id, date: .now)
        try await provider.addTransactions([grocery2, dining2])

        // The write-driven re-emit re-runs uuid's STORED filter: groceries-scoped, including the
        // newly written groceries row, and still excluding the newly written dining row.
        let reEmit = try #require(await iterator.nextSettled())
        #expect(Set(reEmit.data.map(\.id)) == Set([grocery1.id, grocery2.id]))
        #expect(!reEmit.data.contains { $0.categoryId == Category.dining.id })
    }

    // MARK: - simultaneous streams

    @Test(arguments: ProviderKind.allCases)
    func addTransactions_twoSimultaneousStreams_eachReEmitsOwnScope(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendorA = uniqueVendor("VendorA")
        let vendorB = uniqueVendor("VendorB")

        let (streamA, uuidA) = await provider.transactionsStream()
        let (streamB, uuidB) = await provider.transactionsStream()
        var iteratorA = streamA.makeAsyncIterator()
        var iteratorB = streamB.makeAsyncIterator()

        _ = await provider.fetchTransactions(uuid: uuidA, filter: TransactionFilter(vendorSubstring: vendorA))
        _ = await provider.fetchTransactions(uuid: uuidB, filter: TransactionFilter(vendorSubstring: vendorB))
        _ = try #require(await iteratorA.nextSettled())
        _ = try #require(await iteratorB.nextSettled())

        let txA = Transaction(id: UUID().uuidString, amount: 10, vendor: vendorA, categoryId: Category.groceries.id, date: .now)
        let txB = Transaction(id: UUID().uuidString, amount: 20, vendor: vendorB, categoryId: Category.dining.id, date: .now)
        try await provider.addTransactions([txA, txB])

        let updatedA = try #require(await iteratorA.nextSettled())
        let updatedB = try #require(await iteratorB.nextSettled())

        #expect(updatedA.data == [txA])
        #expect(updatedB.data == [txB])
    }

    // MARK: - stale in-flight fetch superseded per uuid

    @Test
    func inMemory_fetchTransactions_staleInFlightFetchIsSupersededPerUuid() async throws {
        let vendorA = uniqueVendor("VendorA")
        let vendorB = uniqueVendor("VendorB")
        let txA = Transaction(id: UUID().uuidString, amount: 10, vendor: vendorA, categoryId: Category.groceries.id, date: .now)
        let txB = Transaction(id: UUID().uuidString, amount: 20, vendor: vendorB, categoryId: Category.dining.id, date: .now)
        let gate = FirstCallLatencyGate()
        let provider = InMemoryTransactionsProvider(transactions: [txA, txB], simulatedLatency: { await gate.latency() })

        let (stream, uuid) = await provider.transactionsStream()
        let recorder = StreamRecorder(stream)

        // Park the vendorA fetch in its simulated latency, then start the vendorB fetch on the SAME
        // uuid. vendorB claims the newer generation, so only vendorB may reach the stream — the
        // now-stale vendorA fetch must not yield after it.
        let staleFetch = Task {
            await provider.fetchTransactions(uuid: uuid, filter: TransactionFilter(vendorSubstring: vendorA))
        }
        await gate.started.wait()
        _ = await provider.fetchTransactions(uuid: uuid, filter: TransactionFilter(vendorSubstring: vendorB))
        await gate.release.signal()
        _ = await staleFetch.value

        let settled = try #require(await recorder.nextSettled())
        #expect(settled.data == [txB])

        // Nothing else arrives — the superseded vendorA fetch never yields.
        let extra = await recorder.nextOrTimeout()
        #expect(extra == nil)
    }

    // MARK: - addTransactions(_:) — fresh id

    @Test(arguments: ProviderKind.allCases)
    func addTransactions_withFreshId_appendsRatherThanReplacing(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")

        let first = Transaction(id: UUID().uuidString, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        try await provider.addTransactions([first])

        let second = Transaction(id: UUID().uuidString, amount: 20, vendor: vendor, categoryId: Category.dining.id, date: .now)
        try await provider.addTransactions([second])

        let result = try await fetch(provider, filter: TransactionFilter(vendorSubstring: vendor))
        #expect(Set(result.map(\.id)) == Set([first.id, second.id]))
    }

    // MARK: - addTransactions(_:) — existing id

    @Test(arguments: ProviderKind.allCases)
    func addTransactions_withExistingId_throwsAlreadyExistsAndLeavesStoreUnchanged(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")
        let id = UUID().uuidString

        let original = Transaction(id: id, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        try await provider.addTransactions([original])

        let conflicting = Transaction(id: id, amount: 999, vendor: vendor, categoryId: Category.dining.id, date: .now)
        await #expect(throws: ProviderError.alreadyExists(id: id)) {
            try await provider.addTransactions([conflicting])
        }

        let result = try await fetch(provider, filter: TransactionFilter(vendorSubstring: vendor))
        #expect(result == [original])
    }

    @Test(arguments: ProviderKind.allCases)
    func addTransactions_batchWithOneExistingId_throwsAndWritesNothing(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")

        let original = Transaction(id: UUID().uuidString, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        try await provider.addTransactions([original])

        let fresh = Transaction(id: UUID().uuidString, amount: 20, vendor: vendor, categoryId: Category.dining.id, date: .now)
        let conflicting = Transaction(id: original.id, amount: 999, vendor: vendor, categoryId: Category.dining.id, date: .now)
        await #expect(throws: ProviderError.alreadyExists(id: original.id)) {
            try await provider.addTransactions([fresh, conflicting])
        }

        let result = try await fetch(provider, filter: TransactionFilter(vendorSubstring: vendor))
        #expect(result == [original])
    }

    // MARK: - addTransactions(_:) — duplicate ids within the batch

    @Test(arguments: ProviderKind.allCases)
    func addTransactions_withDuplicateIdsInBatch_throwsAndWritesNothing(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")
        let id = UUID().uuidString

        let first = Transaction(id: id, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        let second = Transaction(id: id, amount: 20, vendor: vendor, categoryId: Category.dining.id, date: .now)
        await #expect(throws: ProviderError.alreadyExists(id: id)) {
            try await provider.addTransactions([first, second])
        }

        let result = try await fetch(provider, filter: TransactionFilter(vendorSubstring: vendor))
        #expect(result.isEmpty)
    }

    // MARK: - updateTransaction(_:)

    @Test(arguments: ProviderKind.allCases)
    func updateTransaction_withExistingId_replacesStoredTransaction(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")
        let id = UUID().uuidString

        let original = Transaction(id: id, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .distantPast)
        try await provider.addTransactions([original])

        let updated = Transaction(id: id, amount: 999, vendor: "\(vendor)-renamed", categoryId: Category.dining.id, date: .now)
        try await provider.updateTransaction(updated)

        let result = try await fetch(provider, filter: TransactionFilter(vendorSubstring: vendor))
        #expect(result == [updated])
    }

    @Test(arguments: ProviderKind.allCases)
    func updateTransaction_withUnknownId_throwsNotFoundAndWritesNothing(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")

        let unknown = Transaction(id: UUID().uuidString, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        await #expect(throws: ProviderError.notFound(id: unknown.id)) {
            try await provider.updateTransaction(unknown)
        }

        let result = try await fetch(provider, filter: TransactionFilter(vendorSubstring: vendor))
        #expect(result.isEmpty)
    }

    @Test(arguments: ProviderKind.allCases)
    func updateTransaction_reEmitsStoredFilterScope(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")
        let filter = TransactionFilter(categoryIds: [Category.groceries.id], vendorSubstring: vendor)

        let original = Transaction(id: UUID().uuidString, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        try await provider.addTransactions([original])

        let (stream, uuid) = await provider.transactionsStream()
        var iterator = stream.makeAsyncIterator()
        _ = await provider.fetchTransactions(uuid: uuid, filter: filter)
        let initial = try #require(await iterator.nextSettled())
        #expect(initial.data == [original])

        let repriced = Transaction(id: original.id, amount: 42, vendor: vendor, categoryId: Category.groceries.id, date: original.date)
        try await provider.updateTransaction(repriced)
        let afterReprice = try #require(await iterator.nextSettled())
        #expect(afterReprice.data == [repriced])

        let recategorized = Transaction(id: original.id, amount: 42, vendor: vendor, categoryId: Category.dining.id, date: original.date)
        try await provider.updateTransaction(recategorized)
        let afterRecategorize = try #require(await iterator.nextSettled())
        #expect(afterRecategorize.data.isEmpty)
    }

    // MARK: - deleteTransaction(id:)

    @Test(arguments: ProviderKind.allCases)
    func deleteTransaction_withExistingId_removesOnlyThatTransaction(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")
        let doomed = Transaction(id: UUID().uuidString, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        let kept = Transaction(id: UUID().uuidString, amount: 20, vendor: vendor, categoryId: Category.dining.id, date: .now)
        try await provider.addTransactions([doomed, kept])

        try await provider.deleteTransaction(id: doomed.id)

        let result = try await fetch(provider, filter: TransactionFilter(vendorSubstring: vendor))
        #expect(result == [kept])
    }

    @Test(arguments: ProviderKind.allCases)
    func deleteTransaction_withUnknownId_throwsNotFoundAndLeavesStoreUnchanged(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")
        let existing = Transaction(id: UUID().uuidString, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        try await provider.addTransactions([existing])
        let unknownId = UUID().uuidString

        await #expect(throws: ProviderError.notFound(id: unknownId)) {
            try await provider.deleteTransaction(id: unknownId)
        }

        let result = try await fetch(provider, filter: TransactionFilter(vendorSubstring: vendor))
        #expect(result == [existing])
    }

    @Test(arguments: ProviderKind.allCases)
    func deleteTransaction_reEmitsStoredFilterScopeWithoutDeletedRow(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")
        let filter = TransactionFilter(categoryIds: [Category.groceries.id], vendorSubstring: vendor)
        let doomed = Transaction(id: UUID().uuidString, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        let kept = Transaction(id: UUID().uuidString, amount: 20, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        try await provider.addTransactions([doomed, kept])

        let (stream, uuid) = await provider.transactionsStream()
        var iterator = stream.makeAsyncIterator()
        _ = await provider.fetchTransactions(uuid: uuid, filter: filter)
        let initial = try #require(await iterator.nextSettled())
        #expect(Set(initial.data.map(\.id)) == Set([doomed.id, kept.id]))

        try await provider.deleteTransaction(id: doomed.id)

        let reEmit = try #require(await iterator.nextSettled())
        #expect(reEmit.data == [kept])
    }

    @Test(arguments: ProviderKind.allCases)
    func deleteTransaction_thenAddSameId_succeeds(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")
        let transaction = Transaction(id: UUID().uuidString, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        try await provider.addTransactions([transaction])
        try await provider.deleteTransaction(id: transaction.id)

        try await provider.addTransactions([transaction])

        let result = try await fetch(provider, filter: TransactionFilter(vendorSubstring: vendor))
        #expect(result == [transaction])
    }

    // MARK: - fetchTransactions(uuid:filter:) — transactionIds

    @Test(arguments: ProviderKind.allCases)
    func fetchTransactions_withTransactionIds_returnsOnlyThoseTransactions(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        let vendor = uniqueVendor("Vendor")

        let wanted = Transaction(id: UUID().uuidString, amount: 10, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        let other = Transaction(id: UUID().uuidString, amount: 20, vendor: vendor, categoryId: Category.groceries.id, date: .now)
        try await provider.addTransactions([wanted, other])

        let result = try await fetch(provider, filter: TransactionFilter(transactionIds: [wanted.id]))
        #expect(result == [wanted])
    }
}

private nonisolated extension AsyncStream<DataState<Transaction>>.Iterator {
    /// Skips any interim `.loading` emissions and returns the next settled (`.idle`/`.error`) state.
    mutating func nextSettled() async -> DataState<Transaction>? {
        while let state = await next(isolation: #isolation) {
            if state.loadingState != .loading { return state }
        }
        return nil
    }
}
