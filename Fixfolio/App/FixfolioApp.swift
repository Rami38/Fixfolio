import SwiftUI
import SwiftData
import UserNotifications

@main
struct FixfolioApp: App {
    init() {
        // Show warranty reminders even while the app is open.
        UNUserNotificationCenter.current().delegate = NotificationPresenter.shared
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
        }
        // One container for the whole app. Every view below gets
        // `@Environment(\.modelContext)` and `@Query` from here.
        .modelContainer(for: [Device.self, Warranty.self, ServiceRecord.self])
    }
}
