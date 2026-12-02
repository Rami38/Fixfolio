import Foundation
import SwiftData
import UserNotifications

/// Local "your warranty ends soon" notifications. Scheduled on the device,
/// so there is no server, account or internet involved.
enum WarrantyReminders {
    static let daysBefore = 30

    /// Call after a warranty is saved. Replaces any earlier reminder for it.
    static func schedule(for warranty: Warranty) {
        // Copy the values now: the Task below runs later, off this call.
        let id = identifier(for: warranty)
        let deviceName = warranty.device?.name ?? "your device"
        let provider = warranty.provider
        let endDate = warranty.endDate

        Task {
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: [id])

            // Shows the permission prompt the first time only.
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
            guard granted, let trigger = trigger(for: endDate) else { return }

            let content = UNMutableNotificationContent()
            content.title = "Warranty ending soon"
            content.body = "Your \(provider) warranty for \(deviceName) ends on "
                + endDate.formatted(date: .abbreviated, time: .omitted) + "."
            content.sound = .default

            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }

    /// Call before a warranty (or its device) is deleted.
    static func cancel(for warranty: Warranty) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [identifier(for: warranty)])
    }

    /// Normally 9:00, 30 days before the end date.
    /// If that moment has already passed but the warranty is still active,
    /// remind 5 seconds from now instead (this is what you see in the demo).
    /// Expired warranties get no reminder.
    private static func trigger(for endDate: Date) -> UNNotificationTrigger? {
        let calendar = Calendar.current
        guard calendar.startOfDay(for: endDate) >= calendar.startOfDay(for: .now) else { return nil }

        if let reminderDay = calendar.date(byAdding: .day, value: -daysBefore, to: endDate),
           let reminderDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: reminderDay),
           reminderDate > .now {
            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminderDate)
            return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        }
        return UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
    }

    /// A stable text ID per warranty, built from its SwiftData identifier,
    /// so editing a warranty replaces its reminder instead of adding a second one.
    private static func identifier(for warranty: Warranty) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = (try? encoder.encode(warranty.persistentModelID)) ?? Data()
        return "warranty-" + data.base64EncodedString()
    }
}

/// Lets notifications appear as a banner even while Fixfolio is open.
/// Without this, iOS only shows them when the app is in the background.
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationPresenter()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
