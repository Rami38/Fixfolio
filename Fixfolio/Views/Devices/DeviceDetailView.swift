import SwiftUI
import SwiftData

/// Integration point: Dev A owns this file, but the warranty and service
/// sections are separate views owned by Dev B and Dev C, so nobody edits
/// someone else's code.
struct DeviceDetailView: View {
    let device: Device

    var body: some View {
        List {
            Section("Device") {
                LabeledContent("Brand", value: device.brand)
                LabeledContent("Model", value: device.modelName)
                LabeledContent("Category", value: device.category.displayName)
                LabeledContent("Purchased", value: device.purchaseDate.formatted(date: .abbreviated, time: .omitted))
                // TODO(Dev A): serial, price, notes; Edit button -> DeviceFormView(device: device) sheet
            }

            WarrantySection(device: device)   // Dev B
            ServiceSection(device: device)    // Dev C
        }
        .navigationTitle(device.name)
    }
}
