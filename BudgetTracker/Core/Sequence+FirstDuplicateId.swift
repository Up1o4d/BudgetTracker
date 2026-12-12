import Foundation

nonisolated extension Sequence where Element: Identifiable {
    /// The first id that appears more than once, in sequence order. Create-only provider writes
    /// use it to reject a batch that would collide with itself.
    var firstDuplicateId: Element.ID? {
        var seen: Set<Element.ID> = []
        for element in self where !seen.insert(element.id).inserted {
            return element.id
        }
        return nil
    }
}
