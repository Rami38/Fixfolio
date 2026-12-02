import SwiftData
import SwiftUI

/// Root screen. Owns the app's single NavigationStack. Owner: Dev A.
struct DeviceListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Device.name) private var devices: [Device]
    @State private var viewModel = DeviceListViewModel()
    @State private var isShowingAddSheet = false
    @State private var errorMessage: String?
    @State private var isConfirmingDeleteAll = false

    var body: some View {
        let visibleDevices = viewModel.filtered(devices)

        NavigationStack {
            List {
                ForEach(visibleDevices) { device in
                    NavigationLink(value: device) {
                        DeviceRow(device: device)
                    }
                    // Long-press (or right-click in the simulator) a row to delete it.
                    .contextMenu {
                        Button("Delete", systemImage: "trash", role: .destructive) {
                            delete([device])
                        }
                    }
                }
                .onDelete { offsets in
                    delete(offsets.map { visibleDevices[$0] })
                }
            }
            .overlay {
                if devices.isEmpty {
                    ContentUnavailableView {
                        Label("No Devices Yet", systemImage: "laptopcomputer.and.iphone")
                    } description: {
                        Text("Tap + to add a device, or scan a receipt to fill it in automatically.")
                    } actions: {
                        Button("Add Device") { isShowingAddSheet = true }
                            .buttonStyle(.borderedProminent)
                        Button("Load Sample Data") { loadSampleData() }
                    }
                } else if visibleDevices.isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Name or brand")
            .navigationTitle("Fixfolio")
            // Declare destinations ONCE, here, on the stack's root.
            .navigationDestination(for: Device.self) { device in
                DeviceDetailView(device: device)
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Device", systemImage: "plus") {
                        isShowingAddSheet = true
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Menu("More", systemImage: "ellipsis.circle") {
                        Button("Load Sample Data", systemImage: "tray.and.arrow.down") {
                            loadSampleData()
                        }
                        Button("Delete All Devices", systemImage: "trash", role: .destructive) {
                            isConfirmingDeleteAll = true
                        }
                        .disabled(devices.isEmpty)
                    }
                }
                // Edit shows a red ⊖ on every row: quicker than swiping with a mouse.
                if !devices.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        EditButton()
                    }
                }
            }
            .sheet(isPresented: $isShowingAddSheet) {
                DeviceFormView()
            }
            .confirmationDialog(
                "Delete all \(devices.count) devices?",
                isPresented: $isConfirmingDeleteAll,
                titleVisibility: .visible
            ) {
                Button("Delete All", role: .destructive) { delete(devices) }
            } message: {
                Text("Their warranties, receipts and repair history are deleted too. This can't be undone.")
            }
            .alert(
                "Something Went Wrong",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func loadSampleData() {
        do {
            try viewModel.loadSampleData(in: context)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func delete(_ devicesToDelete: [Device]) {
        do {
            try viewModel.delete(devicesToDelete, in: context)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// One line in the device list: icon, name, brand, warranty badge.
private struct DeviceRow: View {
    let device: Device

    /// The active warranty that ends first, if any.
    private var nextWarranty: Warranty? {
        device.warranties.filter(\.isActive).min { $0.endDate < $1.endDate }
    }

    private var subtitle: String {
        [device.brand, device.modelName].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            DeviceIconView(device: device, size: 48)

            VStack(alignment: .leading, spacing: 4) {
                Text(device.name)
                    .font(.headline)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let warranty = nextWarranty {
                    if warranty.daysRemaining <= WarrantyOverviewViewModel.soonThreshold {
                        StatusBadge(text: "\(warranty.daysRemaining) days left", systemImage: "exclamationmark.shield", color: .orange)
                    } else {
                        StatusBadge(text: "Under warranty", systemImage: "checkmark.shield", color: .green)
                    }
                } else if !device.warranties.isEmpty {
                    StatusBadge(text: "Warranty expired", systemImage: "xmark.shield", color: .red)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    DeviceListView()
        .modelContainer(PreviewData().container)
}
