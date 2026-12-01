import SwiftUI
import SwiftData

/// Root screen. Owns the app's single NavigationStack. Owner: Dev A.
struct DeviceListView: View {
    @Query(sort: \Device.name) private var devices: [Device]
    @State private var isShowingAddSheet = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(devices) { device in
                    NavigationLink(value: device) {
                        Label(device.name, systemImage: device.category.systemImage)
                    }
                }
                // TODO(Dev A): .onDelete -> DeviceListViewModel.delete(...)
            }
            .overlay {
                if devices.isEmpty {
                    ContentUnavailableView(
                        "No Devices",
                        systemImage: "laptopcomputer",
                        description: Text("Tap + to add your first device.")
                    )
                }
            }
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
                // TODO(Dev A): DeviceFormView(device: nil)
                Text("Device form goes here")
            }
        }
    }
}

#Preview {
    DeviceListView()
        .modelContainer(for: Device.self, inMemory: true)
}
