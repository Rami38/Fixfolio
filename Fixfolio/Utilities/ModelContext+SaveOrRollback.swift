import SwiftData

extension ModelContext {
    /// Rolls back pending changes if the save fails, then rethrows the original error.
    func saveOrRollback() throws {
        do {
            try save()
        } catch {
            rollback()
            throw error
        }
    }
}
