import SwiftData
import SwiftUI

/// Integration point: Dev A owns this file, but the warranty and service
/// sections are separate views owned by Dev B and Dev C, so nobody edits
/// someone else's code.
struct DeviceDetailView: View {
    let device: Device
    @State private var isEditing = false

    var body: some View {
        List {
            Section("Device") {
                LabeledContent("Category") {
                    Label(device.category.displayName, systemImage: device.category.systemImage)
                }
                optionalRow("Brand", device.brand)
                optionalRow("Model", device.modelName)
                optionalRow("Serial number", device.serialNumber)
            }

            Section("Purchase") {
                LabeledContent(
                    "Date",
                    value: device.purchaseDate.formatted(date: .abbreviated, time: .omitted)
                )
                if let price = device.purchasePrice {
                    LabeledContent(
                        "Price",
                        value: price.formatted(.currency(code: Locale.current.currency?.identifier ?? "CAD"))
                    )
                }
            }

            if !device.notes.isEmpty {
                Section("Notes") {
                    Text(device.notes)
                }
            }

            WarrantySection(device: device)   // Dev B
            ServiceSection(device: device)    // Dev C
        }
        .navigationTitle(device.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { isEditing = true }
            }
        }
        .sheet(isPresented: $isEditing) {
            DeviceFormView(device: device)
        }
    }

    /// Shows a row only when the field was filled in.
    @ViewBuilder
    private func optionalRow(_ title: String, _ value: String) -> some View {
        if !value.isEmpty {
            LabeledContent(title, value: value)
        }
    }
}
