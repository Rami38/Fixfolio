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

    /// Adds the demo devices from SampleData (can be loaded more than once).
    func loadSampleData(in context: ModelContext) throws {
        SampleData.insert(into: context)
        try context.saveOrRollback()
    }

    /// Deleting a device also deletes its warranties and service records (cascade rule).
    func delete(_ devices: [Device], in context: ModelContext) throws {
        for device in devices {
            device.warranties.forEach(WarrantyReminders.cancel)
            context.delete(device)
        }
        try context.saveOrRollback()
    }
}
