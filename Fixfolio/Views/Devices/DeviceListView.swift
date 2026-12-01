import SwiftData
import SwiftUI

/// Root screen. Owns the app's single NavigationStack. Owner: Dev A.
struct DeviceListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Device.name) private var devices: [Device]
    @State private var viewModel = DeviceListViewModel()
    @State private var isShowingAddSheet = false
    @State private var errorMessage: String?

    var body: some View {
        let visibleDevices = viewModel.filtered(devices)

        NavigationStack {
            List {
                ForEach(visibleDevices) { device in
                    NavigationLink(value: device) {
                        DeviceRow(device: device)
                    }
                }
                .onDelete { offsets in
                    delete(offsets.map { visibleDevices[$0] })
                }
            }
            .overlay {
                if devices.isEmpty {
                    ContentUnavailableView(
                        "No Devices",
                        systemImage: "laptopcomputer",
                        description: Text("Tap + to add your first device.")
                    )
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
            }
            .sheet(isPresented: $isShowingAddSheet) {
                DeviceFormView()
            }
            .alert(
                "Couldn't Delete Device",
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

    private var hasActiveWarranty: Bool {
        device.warranties.contains { $0.isActive }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: device.category.systemImage)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(device.name)
                if !device.brand.isEmpty {
                    Text(device.brand)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if hasActiveWarranty {
                Image(systemName: "checkmark.shield.fill")
                    .foregroundStyle(.green)
                    .accessibilityLabel("Under warranty")
            }
        }
    }
}

#Preview {
    DeviceListView()
        .modelContainer(for: Device.self, inMemory: true)
}
