import Foundation

protocol CategoriesProviderProtocol: Sendable {
    func categoriesStream() async -> (AsyncStream<DataState<Category>>, UUID)

    @discardableResult
    func fetchCategories(uuid: UUID) async -> Result<[Category], Error>

    /// Create-only, all or nothing. Throws `ProviderError.alreadyExists(id:)` without writing
    /// anything if any id is already stored or appears twice in the batch. On success, re-emits
    /// every fetched stream.
    func addCategories(_ categories: [Category]) async throws

    /// Replaces the stored category with the same id. Throws `ProviderError.notFound(id:)`
    /// without writing anything if there is none. On success, re-emits every fetched stream.
    func updateCategory(_ category: Category) async throws
}
