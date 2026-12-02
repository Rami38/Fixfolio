import SwiftData
import SwiftUI

/// Integration point: Dev A owns this file, but the warranty and service
/// sections are separate views owned by Dev B and Dev C, so nobody edits
/// someone else's code.
struct DeviceDetailView: View {
    let device: Device
    @State private var isEditing = false
    @State private var isConfirmingDelete = false
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            header

            Section("Device") {
                LabeledContent("Category") {
                    Label(device.category.displayName, systemImage: device.category.systemImage)
                        .foregroundStyle(device.category.color)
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

            Section {
                Button("Delete Device", systemImage: "trash", role: .destructive) {
                    isConfirmingDelete = true
                }
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(device.name)
        .navigationBarTitleDisplayMode(.inline)   // the header already shows the name in large type
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { isEditing = true }
            }
        }
        .sheet(isPresented: $isEditing) {
            DeviceFormView(device: device)
        }
        .confirmationDialog(
            "Delete \(device.name)?",
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete Device", role: .destructive) { deleteDevice() }
        } message: {
            Text("Its warranties, receipts and repair history are deleted too.")
        }
    }

    /// Goes back to the list first, then deletes: this screen must not
    /// redraw a device that no longer exists.
    private func deleteDevice() {
        let deviceToDelete = device
        let context = context
        dismiss()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))   // let the back animation finish
            try? DeviceListViewModel().delete([deviceToDelete], in: context)
        }
    }

    /// Big picture, name and warranty status at the top of the screen.
    private var header: some View {
        Section {
            VStack(spacing: 10) {
                DeviceIconView(device: device, size: 110)
                    .shadow(color: device.category.color.opacity(0.35), radius: 12, y: 6)

                Text(device.name)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)

                let subtitle = [device.brand, device.modelName].filter { !$0.isEmpty }.joined(separator: " · ")
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .foregroundStyle(.secondary)
                }

                warrantyBadge
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .listRowBackground(Color.clear)
        }
    }

    @ViewBuilder
    private var warrantyBadge: some View {
        if let warranty = device.warranties.filter(\.isActive).min(by: { $0.endDate < $1.endDate }) {
            if warranty.daysRemaining <= WarrantyOverviewViewModel.soonThreshold {
                StatusBadge(text: "Warranty ends in \(warranty.daysRemaining) days", systemImage: "exclamationmark.shield", color: .orange)
            } else {
                StatusBadge(text: "Under warranty", systemImage: "checkmark.shield", color: .green)
            }
        } else if !device.warranties.isEmpty {
            StatusBadge(text: "Warranty expired", systemImage: "xmark.shield", color: .red)
        } else {
            StatusBadge(text: "No warranty added", systemImage: "shield", color: .secondary)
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
