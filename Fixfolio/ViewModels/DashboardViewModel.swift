import Foundation

/// All the numbers on the Dashboard tab, computed from the device list.
/// A plain struct: the view rebuilds it whenever its @Query changes,
/// so the dashboard is always up to date.
struct DashboardViewModel {
    /// One bar segment in the "Spending by category" chart.
    struct SpendingPoint: Identifiable {
        let category: String
        let type: String        // "Purchase" or "Service"
        let amount: Double
        var id: String { category + type }
    }

    let deviceCount: Int
    let coveredDeviceCount: Int
    let totalPurchaseCost: Double
    let totalServiceCost: Double
    let serviceRecordCount: Int
    let nextExpiringWarranty: Warranty?
    let spendingPoints: [SpendingPoint]
    let chartCategoryCount: Int

    init(devices: [Device]) {
        deviceCount = devices.count
        coveredDeviceCount = devices.filter { $0.warranties.contains(where: \.isActive) }.count
        totalPurchaseCost = devices.compactMap(\.purchasePrice).reduce(0, +)

        let records = devices.flatMap(\.serviceRecords)
        totalServiceCost = records.compactMap(\.cost).reduce(0, +)
        serviceRecordCount = records.count

        nextExpiringWarranty = devices
            .flatMap(\.warranties)
            .filter(\.isActive)
            .min { $0.endDate < $1.endDate }

        // Purchase + service money per category, only categories that have any.
        var points: [SpendingPoint] = []
        for category in DeviceCategory.allCases {
            let inCategory = devices.filter { $0.category == category }
            let purchase = inCategory.compactMap(\.purchasePrice).reduce(0, +)
            let service = inCategory.flatMap(\.serviceRecords).compactMap(\.cost).reduce(0, +)
            if purchase > 0 {
                points.append(SpendingPoint(category: category.displayName, type: "Purchase", amount: purchase))
            }
            if service > 0 {
                points.append(SpendingPoint(category: category.displayName, type: "Service", amount: service))
            }
        }
        spendingPoints = points
        chartCategoryCount = Set(points.map(\.category)).count
    }
}
