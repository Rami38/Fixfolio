import Foundation
import SwiftData

/// A warranty (manufacturer, extended, store plan) plus its proof of purchase.
/// The receipt lives here because a warranty claim needs the receipt.
@Model
final class Warranty {
    var provider: String = ""
    var startDate: Date = Date.now
    var endDate: Date = Date.now
    var coverageNotes: String = ""
    var storeName: String = ""
    var receiptNumber: String = ""

    /// Receipt photo. `.externalStorage` keeps large blobs out of the SQLite row.
    @Attribute(.externalStorage)
    var receiptImageData: Data? = nil

    /// Set this (or append to `device.warranties`). Never set both.
    var device: Device?

    var isActive: Bool { endDate >= Date.now }

    /// Negative once expired.
    var daysRemaining: Int {
        Calendar.current.dateComponents([.day], from: Date.now, to: endDate).day ?? 0
    }

    init(
        provider: String,
        startDate: Date = .now,
        endDate: Date,
        coverageNotes: String = "",
        storeName: String = "",
        receiptNumber: String = "",
        receiptImageData: Data? = nil
    ) {
        self.provider = provider
        self.startDate = startDate
        self.endDate = endDate
        self.coverageNotes = coverageNotes
        self.storeName = storeName
        self.receiptNumber = receiptNumber
        self.receiptImageData = receiptImageData
    }
}
