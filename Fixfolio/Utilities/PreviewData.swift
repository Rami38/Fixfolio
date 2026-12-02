import Foundation
import SwiftData

/// A fresh, seeded store for each preview. Use `PreviewData().container` for lists.
@MainActor
struct PreviewData {
    let container: ModelContainer
    let phone: Device
    let laptop: Device

    init() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        func date(daysFromToday days: Int) -> Date {
            calendar.date(byAdding: .day, value: days, to: today) ?? today
        }

        do {
            let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
            let container = try ModelContainer(
                for: Device.self, Warranty.self, ServiceRecord.self,
                configurations: configuration
            )
            let context = container.mainContext
            let phone = Device(
                name: "My iPhone",
                brand: "Apple",
                modelName: "iPhone 15",
                category: .phone,
                purchaseDate: date(daysFromToday: -300),
                purchasePrice: 999
            )
            let laptop = Device(
                name: "School Laptop",
                brand: "Apple",
                modelName: "MacBook Air",
                category: .laptop,
                purchaseDate: date(daysFromToday: -90)
            )
            context.insert(phone)
            context.insert(laptop)

            let warranty = Warranty(
                provider: "Apple",
                startDate: phone.purchaseDate,
                endDate: date(daysFromToday: 65),
                coverageNotes: "Limited hardware warranty."
            )
            context.insert(warranty)
            warranty.device = phone

            let repair = ServiceRecord(
                title: "Screen replacement",
                kind: .repair,
                date: date(daysFromToday: -120),
                details: "Replaced the cracked display.",
                serviceProvider: "Apple Store",
                cost: 119.99
            )
            let maintenance = ServiceRecord(
                title: "Charging port cleaning",
                kind: .maintenance,
                date: date(daysFromToday: -14),
                details: "Removed lint from the charging port."
            )
            for record in [repair, maintenance] {
                context.insert(record)
                record.device = phone
            }

            try context.save()
            self.container = container
            self.phone = phone
            self.laptop = laptop
        } catch {
            fatalError("Could not prepare preview data: \(error)")
        }
    }
}
