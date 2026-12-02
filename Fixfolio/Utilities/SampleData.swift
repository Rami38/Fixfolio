import Foundation
import SwiftData

/// Realistic demo content for "Load Sample Data": 7 devices with warranties
/// (expiring soon, active, expired) and repair / maintenance history.
/// Dates are relative to today, so the demo always looks current.
enum SampleData {
    static func insert(into context: ModelContext) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        func days(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today) ?? today }

        func add(
            _ device: Device,
            warranties: [Warranty] = [],
            records: [ServiceRecord] = []
        ) {
            context.insert(device)
            for warranty in warranties {
                context.insert(warranty)
                warranty.device = device
            }
            for record in records {
                context.insert(record)
                record.device = device
            }
        }

        add(
            Device(name: "My iPhone", brand: "Apple", modelName: "iPhone 15 Pro", serialNumber: "F2LXK9PQ1N",
                   category: .phone, purchaseDate: days(-345), purchasePrice: 1399.99,
                   notes: "Blue titanium, 256 GB."),
            warranties: [
                Warranty(provider: "Apple", startDate: days(-345), endDate: days(20),
                         coverageNotes: "Limited 1-year hardware warranty.", storeName: "Apple Sainte-Catherine",
                         receiptNumber: "W8812345"),
                Warranty(provider: "AppleCare+", startDate: days(-345), endDate: days(385),
                         coverageNotes: "Accidental damage, 2 incidents per year.", storeName: "Apple Sainte-Catherine"),
            ],
            records: [
                ServiceRecord(title: "Screen replacement", kind: .repair, date: days(-120),
                              details: "Cracked display after a drop.", serviceProvider: "Apple Store", cost: 39.00),
                ServiceRecord(title: "Battery health check", kind: .maintenance, date: days(-30),
                              details: "Battery at 94%.", serviceProvider: "Apple Store"),
            ]
        )

        add(
            Device(name: "School Laptop", brand: "Apple", modelName: "MacBook Air M3", serialNumber: "C02ZK1MAQ6L4",
                   category: .laptop, purchaseDate: days(-130), purchasePrice: 1499.00),
            warranties: [
                Warranty(provider: "Apple", startDate: days(-130), endDate: days(235),
                         coverageNotes: "Limited 1-year hardware warranty.", storeName: "Best Buy", receiptNumber: "BB-55120931"),
            ],
            records: [
                ServiceRecord(title: "Keyboard cleaning", kind: .maintenance, date: days(-15),
                              details: "Compressed air, keys cleaned.", serviceProvider: "Self"),
            ]
        )

        add(
            Device(name: "Old iPad", brand: "Apple", modelName: "iPad Air (4th gen)",
                   category: .tablet, purchaseDate: days(-900), purchasePrice: 799.00),
            warranties: [
                Warranty(provider: "Apple", startDate: days(-900), endDate: days(-535),
                         coverageNotes: "Expired.", storeName: "Costco"),
            ],
            records: [
                ServiceRecord(title: "Charging port repair", kind: .repair, date: days(-400),
                              details: "Port replaced, out of warranty.", serviceProvider: "uBreakiFix", cost: 149.99),
            ]
        )

        add(
            Device(name: "Noise-cancelling Headphones", brand: "Sony", modelName: "WH-1000XM5",
                   category: .audio, purchaseDate: days(-240), purchasePrice: 449.99),
            warranties: [
                Warranty(provider: "Sony", startDate: days(-240), endDate: days(125),
                         coverageNotes: "1-year manufacturer warranty.", storeName: "Best Buy", receiptNumber: "BB-55029814"),
            ],
            records: [
                ServiceRecord(title: "Ear pads replaced", kind: .maintenance, date: days(-10),
                              serviceProvider: "Sony online store", cost: 34.99),
            ]
        )

        add(
            Device(name: "Apple Watch", brand: "Apple", modelName: "Series 9",
                   category: .wearable, purchaseDate: days(-395), purchasePrice: 529.00),
            warranties: [
                Warranty(provider: "Apple", startDate: days(-395), endDate: days(-30),
                         coverageNotes: "Expired last month.", storeName: "Apple Online"),
            ]
        )

        add(
            Device(name: "Washing Machine", brand: "LG", modelName: "WM4000HWA", serialNumber: "LG-907KWZX",
                   category: .appliance, purchaseDate: days(-1100), purchasePrice: 1099.00,
                   notes: "Front-load, basement."),
            warranties: [
                Warranty(provider: "LG Extended Care", startDate: days(-1100), endDate: days(725),
                         coverageNotes: "5-year parts and labour.", storeName: "Home Depot", receiptNumber: "HD-7718-2203"),
            ],
            records: [
                ServiceRecord(title: "Drain pump replaced", kind: .repair, date: days(-200),
                              details: "Covered by extended warranty.", serviceProvider: "LG technician", cost: 0),
                ServiceRecord(title: "Drum cleaning cycle", kind: .maintenance, date: days(-7),
                              serviceProvider: "Self"),
            ]
        )

        add(
            Device(name: "Gaming PC", brand: "Custom build", modelName: "RTX 4070 / Ryzen 7",
                   category: .desktop, purchaseDate: days(-540), purchasePrice: 1899.00),
            warranties: [
                Warranty(provider: "Canada Computers", startDate: days(-540), endDate: days(190),
                         coverageNotes: "2-year store warranty.", storeName: "Canada Computers", receiptNumber: "CC-30419"),
            ],
            records: [
                ServiceRecord(title: "GPU fan replaced", kind: .repair, date: days(-60),
                              details: "Fan was rattling.", serviceProvider: "Canada Computers", cost: 85.00),
                ServiceRecord(title: "Dust cleaning + new thermal paste", kind: .maintenance, date: days(-25),
                              serviceProvider: "Self", cost: 12.99),
            ]
        )
    }
}
