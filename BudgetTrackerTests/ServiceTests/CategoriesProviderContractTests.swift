@testable import BudgetTracker
import Foundation
import SwiftData
import Testing

/// Contract tests for `CategoriesProviderProtocol`, run against every production provider so the
/// observable behavior stays identical between them. Two halves:
/// - Write contract: `addCategories(_:)` is create-only and all or nothing — an id that is
///   already stored, or repeated within the batch, throws `ProviderError.alreadyExists` and writes
///   nothing. `updateCategory(_:)` replaces an existing category in place, throws
///   `ProviderError.notFound` for an unknown id, and re-emits like any other write.
/// - Stream contract (`categoriesStream()` / `fetchCategories(uuid:)`): the stream is a silent
///   channel until the first `fetchCategories` pushes content; every subsequent write re-emits to
///   every registered stream; and a stale in-flight fetch is superseded per uuid. Unlike
///   transactions, `fetchCategories(uuid:)` takes no filter, so there's no per-stream scope to
///   differentiate — tests are adapted accordingly (see comments below).
struct CategoriesProviderContractTests {
    enum ProviderKind: String, CaseIterable {
        case swiftData
        case inMemory
    }

    private func makeProvider(_ kind: ProviderKind) throws -> any CategoriesProviderProtocol {
        switch kind {
        case .swiftData:
            let container = try ModelContainer(
                for: StoredCategory.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true)
            )
            return SwiftDataCategoriesProvider(modelContainer: container)
        case .inMemory:
            return InMemoryCategoriesProvider(categories: [], simulatedLatency: {})
        }
    }

    private let renamedGroceries = BudgetTracker.Category(
        id: Category.groceries.id, name: "Renamed", symbolName: "star.fill", colorHex: "#000000"
    )

    private func fetch(_ provider: any CategoriesProviderProtocol) async throws -> [BudgetTracker.Category] {
        let (stream, uuid) = await provider.categoriesStream()
        defer { withExtendedLifetime(stream) {} }
        return try await provider.fetchCategories(uuid: uuid).get()
    }

    // MARK: - addCategories(_:) — fresh id

    @Test(arguments: ProviderKind.allCases)
    func addCategories_withFreshId_appendsRatherThanReplacing(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        try await provider.addCategories([.groceries])

        try await provider.addCategories([.rent])

        let result = try await fetch(provider)
        #expect(Set(result.map(\.id)) == Set([Category.groceries.id, Category.rent.id]))
    }

    // MARK: - addCategories(_:) — existing id

    @Test(arguments: ProviderKind.allCases)
    func addCategories_withExistingId_throwsAlreadyExistsAndLeavesStoreUnchanged(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        try await provider.addCategories([.groceries])

        await #expect(throws: ProviderError.alreadyExists(id: Category.groceries.id)) {
            try await provider.addCategories([renamedGroceries])
        }

        let result = try await fetch(provider)
        #expect(result == [.groceries])
    }

    @Test(arguments: ProviderKind.allCases)
    func addCategories_batchWithOneExistingId_throwsAndWritesNothing(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        try await provider.addCategories([.groceries])

        await #expect(throws: ProviderError.alreadyExists(id: Category.groceries.id)) {
            try await provider.addCategories([.rent, renamedGroceries])
        }

        let result = try await fetch(provider)
        #expect(result == [.groceries])
    }

    // MARK: - addCategories(_:) — duplicate ids within the batch

    @Test(arguments: ProviderKind.allCases)
    func addCategories_withDuplicateIdsInBatch_throwsAndWritesNothing(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)

        await #expect(throws: ProviderError.alreadyExists(id: Category.groceries.id)) {
            try await provider.addCategories([.groceries, renamedGroceries])
        }

        let result = try await fetch(provider)
        #expect(result.isEmpty)
    }

    // MARK: - updateCategory(_:)

    @Test(arguments: ProviderKind.allCases)
    func updateCategory_withExistingId_replacesStoredCategory(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        try await provider.addCategories([.groceries])

        try await provider.updateCategory(renamedGroceries)

        let result = try await fetch(provider)
        #expect(result == [renamedGroceries])
    }

    @Test(arguments: ProviderKind.allCases)
    func updateCategory_withUnknownId_throwsNotFoundAndWritesNothing(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)

        await #expect(throws: ProviderError.notFound(id: Category.groceries.id)) {
            try await provider.updateCategory(.groceries)
        }

        let result = try await fetch(provider)
        #expect(result.isEmpty)
    }

    @Test(arguments: ProviderKind.allCases)
    func updateCategory_reEmitsToEveryFetchedStream(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        try await provider.addCategories([.groceries])

        let (streamA, uuidA) = await provider.categoriesStream()
        let (streamB, uuidB) = await provider.categoriesStream()
        var iteratorA = streamA.makeAsyncIterator()
        var iteratorB = streamB.makeAsyncIterator()
        _ = await provider.fetchCategories(uuid: uuidA)
        _ = await provider.fetchCategories(uuid: uuidB)
        _ = try #require(await iteratorA.nextSettled())
        _ = try #require(await iteratorB.nextSettled())

        try await provider.updateCategory(renamedGroceries)

        let updatedA = try #require(await iteratorA.nextSettled())
        let updatedB = try #require(await iteratorB.nextSettled())
        #expect(updatedA.data == [renamedGroceries])
        #expect(updatedB.data == [renamedGroceries])
    }

    // MARK: - write-driven re-emit includes new category

    @Test(arguments: ProviderKind.allCases)
    func fetchCategories_thenWrite_reEmitsIncludingNewCategory(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        try await provider.addCategories([.groceries])

        let (stream, uuid) = await provider.categoriesStream()
        var iterator = stream.makeAsyncIterator()

        _ = await provider.fetchCategories(uuid: uuid)
        let initial = try #require(await iterator.nextSettled())
        #expect(Set(initial.data.map(\.id)) == Set([Category.groceries.id]))

        try await provider.addCategories([.rent])

        let reEmit = try #require(await iterator.nextSettled())
        #expect(Set(reEmit.data.map(\.id)) == Set([Category.groceries.id, Category.rent.id]))
    }

    // MARK: - simultaneous streams

    @Test(arguments: ProviderKind.allCases)
    func addCategories_twoSimultaneousStreams_bothReEmitFullList(kind: ProviderKind) async throws {
        let provider = try makeProvider(kind)
        try await provider.addCategories([.groceries])

        let (streamA, uuidA) = await provider.categoriesStream()
        let (streamB, uuidB) = await provider.categoriesStream()
        var iteratorA = streamA.makeAsyncIterator()
        var iteratorB = streamB.makeAsyncIterator()

        _ = await provider.fetchCategories(uuid: uuidA)
        _ = await provider.fetchCategories(uuid: uuidB)
        _ = try #require(await iteratorA.nextSettled())
        _ = try #require(await iteratorB.nextSettled())

        try await provider.addCategories([.rent])

        // No per-stream scope exists to differentiate (unlike transactions' filter), so this
        // proves the still-meaningful half: every registered stream — not just the one that
        // triggered the write — gets re-emitted the full updated list.
        let updatedA = try #require(await iteratorA.nextSettled())
        let updatedB = try #require(await iteratorB.nextSettled())

        #expect(Set(updatedA.data.map(\.id)) == Set([Category.groceries.id, Category.rent.id]))
        #expect(Set(updatedB.data.map(\.id)) == Set([Category.groceries.id, Category.rent.id]))
    }

    // MARK: - stale in-flight fetch superseded per uuid

    @Test
    func inMemory_fetchCategories_staleInFlightFetchIsSupersededPerUuid() async throws {
        let gate = FirstCallLatencyGate()
        let provider = InMemoryCategoriesProvider(categories: [.groceries], simulatedLatency: { await gate.latency() })

        let (stream, uuid) = await provider.categoriesStream()
        let recorder = StreamRecorder(stream)

        // Categories has no filter to make the stale and fresh fetches content-distinguishable
        // (unlike transactions' vendorA/vendorB), so this proves the weaker but still meaningful
        // half of the contract: two concurrent fetches on the same uuid collapse into exactly one
        // settled emission, never two, regardless of which one the registry considers current.
        let staleFetch = Task {
            await provider.fetchCategories(uuid: uuid)
        }
        await gate.started.wait() // the stale fetch is now parked in its simulated latency
        _ = await provider.fetchCategories(uuid: uuid)
        await gate.release.signal()
        _ = await staleFetch.value

        let settled = try #require(await recorder.nextSettled())
        #expect(Set(settled.data.map(\.id)) == Set([Category.groceries.id]))

        // Nothing else arrives — the superseded fetch never yields.
        let extra = await recorder.nextOrTimeout()
        #expect(extra == nil)
    }
}

private nonisolated extension AsyncStream<DataState<BudgetTracker.Category>>.Iterator {
    /// Skips any interim `.loading` emissions and returns the next settled (`.idle`/`.error`) state.
    mutating func nextSettled() async -> DataState<BudgetTracker.Category>? {
        while let state = await next(isolation: #isolation) {
            if state.loadingState != .loading { return state }
        }
        return nil
    }
}
