import Foundation
import Observation
import SwiftData

/// Search and delete logic for DeviceListView.
/// The list itself comes from @Query in the view, which keeps it live.
@Observable
final class DeviceListViewModel {
    var searchText = ""

    /// Devices whose name or brand contains the search text.
    func filtered(_ devices: [Device]) -> [Device] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return devices }
        return devices.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || $0.brand.localizedCaseInsensitiveContains(query)
        }
    }

    /// Deleting a device also deletes its warranties and service records (cascade rule).
    func delete(_ devices: [Device], in context: ModelContext) throws {
        for device in devices {
            context.delete(device)
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
