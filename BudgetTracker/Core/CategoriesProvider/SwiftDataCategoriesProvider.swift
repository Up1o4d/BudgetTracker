import Foundation
import SwiftData

actor SwiftDataCategoriesProvider: CategoriesProviderProtocol {
    private let modelContainer: ModelContainer
    private lazy var modelContext: ModelContext = .init(modelContainer)

    private let registry = DataStreamRegistry<Category>()

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func categoriesStream() async -> (AsyncStream<DataState<Category>>, UUID) {
        await registry.makeStream()
    }

    @discardableResult
    func fetchCategories(uuid: UUID) async -> Result<[Category], Error> {
        let settled = await registry.fetch(uuid: uuid) { [weak self] in
            guard let self else { throw ProviderError.unknown }
            return try await self.fetchAll()
        }

        return settled.loadingState == .error
            ? .failure(settled.error ?? ProviderError.unknown)
            : .success(settled.data)
    }

    func addCategories(_ categories: [Category]) async throws {
        // Validate the whole batch before inserting anything. The explicit lookup is required:
        // `@Attribute(.unique)` would otherwise turn an insert with a stored id into a silent upsert.
        if let duplicateId = categories.firstDuplicateId {
            throw ProviderError.alreadyExists(id: duplicateId)
        }
        if let existing = try fetchStored(ids: categories.map(\.id), limit: 1).first {
            throw ProviderError.alreadyExists(id: existing.id)
        }

        for category in categories {
            modelContext.insert(StoredCategory(category: category))
        }

        try modelContext.save()

        // The provider is the sole writer, so every write path (add, update, and any future
        // delete) must re-emit the registered streams here, or observers go stale.
        await registry.refetchAll()
    }

    func updateCategory(_ category: Category) async throws {
        guard let stored = try fetchStored(ids: [category.id], limit: 1).first else {
            throw ProviderError.notFound(id: category.id)
        }

        stored.name = category.name
        stored.symbolName = category.symbolName
        stored.colorHex = category.colorHex
        try modelContext.save()

        await registry.refetchAll()
    }

    private func fetchStored(ids: [String], limit: Int? = nil) throws -> [StoredCategory] {
        var descriptor = FetchDescriptor<StoredCategory>(
            predicate: #Predicate { ids.contains($0.id) }
        )
        descriptor.fetchLimit = limit
        return try modelContext.fetch(descriptor)
    }

    private func fetchAll() throws -> [Category] {
        let descriptor = FetchDescriptor<StoredCategory>()
        return try modelContext.fetch(descriptor).map(\.asCategory)
    }
}
