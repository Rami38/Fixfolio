import Foundation
import SwiftData

/// Root entity. Owns its warranties and service records:
/// deleting a Device deletes them too (cascade).
@Model
final class Device {
    var name: String = ""
    var brand: String = ""
    var modelName: String = ""          // not "model": avoids confusion with @Model / SwiftData terms
    var serialNumber: String = ""
    var categoryRaw: String = "other"   // use `category` in code, never this directly
    var purchaseDate: Date = Date.now
    var purchasePrice: Double? = nil
    var notes: String = ""
    var createdAt: Date = Date.now

    /// Optional photo of the device (a small JPEG, see ImageResizer).
    /// New optional field with a default, so existing stores migrate automatically.
    @Attribute(.externalStorage)
    var photoData: Data? = nil

    // The inverse is declared on THIS side only. Warranty.device has no @Relationship.
    @Relationship(deleteRule: .cascade, inverse: \Warranty.device)
    var warranties: [Warranty] = []

    @Relationship(deleteRule: .cascade, inverse: \ServiceRecord.device)
    var serviceRecords: [ServiceRecord] = []

    /// Computed: not persisted. Wraps `categoryRaw`.
    var category: DeviceCategory {
        get { DeviceCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    init(
        name: String,
        brand: String = "",
        modelName: String = "",
        serialNumber: String = "",
        category: DeviceCategory = .other,
        purchaseDate: Date = .now,
        purchasePrice: Double? = nil,
        notes: String = ""
    ) {
        self.name = name
        self.brand = brand
        self.modelName = modelName
        self.serialNumber = serialNumber
        self.categoryRaw = category.rawValue
        self.purchaseDate = purchaseDate
        self.purchasePrice = purchasePrice
        self.notes = notes
        self.createdAt = .now
    }
}
