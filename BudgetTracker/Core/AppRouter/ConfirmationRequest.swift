import Foundation

/// A generic confirm/cancel prompt, presented with `AppRouter.presentConfirmation(_:)` as a
/// half-height sheet. Every way of dismissing it calls exactly one of `onConfirm` / `onCancel`.
///
/// Equality and hashing use `id` only: closures aren't `Hashable`, and `AppSheet` must be.
struct ConfirmationRequest: Identifiable, Hashable {
    enum Role {
        case standard
        case destructive
    }

    let id = UUID()
    /// Already-localized strings, so callers can format them (e.g. with amounts) first.
    let title: String
    let message: String
    let confirmTitle: String
    var confirmSystemImage: String? = nil
    var role: Role = .standard
    let onConfirm: () -> Void
    var onCancel: () -> Void = {}

    static func == (lhs: ConfirmationRequest, rhs: ConfirmationRequest) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
