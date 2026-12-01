import SwiftUI
import SwiftData

@main
struct FixfolioApp: App {
    var body: some Scene {
        WindowGroup {
            DeviceListView()
        }
        // One container for the whole app. Every view below gets
        // `@Environment(\.modelContext)` and `@Query` from here.
        .modelContainer(for: [Device.self, Warranty.self, ServiceRecord.self])
    }
}
