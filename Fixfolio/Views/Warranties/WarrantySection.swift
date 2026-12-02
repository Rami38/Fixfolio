import SwiftUI
import SwiftData

/// Embedded in DeviceDetailView. Owner: Dev B.
struct WarrantySection: View {
    @Environment(\.modelContext) private var context
    let device: Device
    @State private var isAddingWarranty = false
    @State private var selectedWarranty: Warranty?
    @State private var deleteErrorMessage: String?

    var body: some View {
        Section("Warranties") {
            if device.warranties.isEmpty {
                Text("No warranties yet")
                    .foregroundStyle(.secondary)
            }
            ForEach(device.warranties.sorted { $0.endDate > $1.endDate }) { warranty in
                Button {
                    selectedWarranty = warranty
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(warranty.provider)
                                .foregroundStyle(.primary)
                            Text(warranty.isActive ? "\(warranty.daysRemaining) days left" : "Expired")
                                .font(.caption)
                                .foregroundStyle(warranty.isActive ? Color.secondary : Color.red)
                        }

                        Spacer()

                        if warranty.receiptImageData != nil {
                            Image(systemName: "doc.text.image")
                                .foregroundStyle(.secondary)
                                .accessibilityLabel("Receipt attached")
                        }

                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .swipeActions {
                    Button("Delete", role: .destructive) {
                        do {
                            try WarrantyFormViewModel.delete(warranty, in: context)
                        } catch {
                            deleteErrorMessage = "The warranty could not be deleted. \(error.localizedDescription)"
                        }
                    }
                }
            }

            Button {
                isAddingWarranty = true
            } label: {
                Label("Add Warranty", systemImage: "plus")
            }
        }
        .sheet(isPresented: $isAddingWarranty) {
            WarrantyFormView(device: device)
        }
        .sheet(item: $selectedWarranty) { warranty in
            WarrantyFormView(device: device, warranty: warranty)
        }
        .alert(
            "Couldn’t Delete Warranty",
            isPresented: Binding(
                get: { deleteErrorMessage != nil },
                set: { if !$0 { deleteErrorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { deleteErrorMessage = nil }
        } message: {
            Text(deleteErrorMessage ?? "")
        }
    }
}

#Preview("Warranties") {
    let sample = PreviewData()
    List {
        WarrantySection(device: sample.phone)
    }
    .modelContainer(sample.container)
}
