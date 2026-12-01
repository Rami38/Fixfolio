import SwiftUI

/// Embedded in DeviceDetailView. Owner: Dev C.
struct ServiceSection: View {
    let device: Device

    var body: some View {
        Section("Repair & Maintenance") {
            if device.serviceRecords.isEmpty {
                Text("No service history yet").foregroundStyle(.secondary)
            }
            ForEach(device.serviceRecords.sorted { $0.date > $1.date }) { record in
                Label(record.title, systemImage: record.kind.systemImage)
            }
            // TODO(Dev C): "Add Record" button -> ServiceRecordFormView sheet; tap row -> edit sheet; swipe delete
        }
    }
}
