import Foundation

/// Shared error domain for the provider layer. A single home so providers don't each redefine
/// their own error type; add cases here as new provider failure modes arise.
enum ProviderError: Error, Equatable {
    case unknown
    /// A create-only write (`addTransactions`, `addCategories`) hit an id that is already stored
    /// or appears twice in the batch. Nothing in the batch was written.
    case alreadyExists(id: String)
    /// An update targeted an id that isn't stored. Nothing was written.
    case notFound(id: String)
}
