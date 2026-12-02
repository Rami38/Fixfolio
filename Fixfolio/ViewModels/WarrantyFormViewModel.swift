import Foundation
import Observation
import SwiftData

@Observable
final class WarrantyFormViewModel {
    var provider = ""
    var startDate = Date.now
    var endDate = Date.now
    var storeName = ""
    var receiptNumber = ""
    var coverageNotes = ""
    var receiptImageData: Data?

    private let device: Device
    private let warranty: Warranty?

    var isEditing: Bool { warranty != nil }

    // Receipt scanning (on-device AI)
    var isScanning = false
    var scanFindings: [String] = []
    var scanErrorMessage: String?

    /// Reads the attached receipt photo and fills the form with what it finds.
    @MainActor
    func scanReceipt() async {
        guard let data = receiptImageData, !isScanning else { return }
        isScanning = true
        scanFindings = []
        defer { isScanning = false }

        do {
            let result = try await ReceiptScanner.scan(data)
            apply(result)
        } catch {
            scanErrorMessage = error.localizedDescription
        }
    }

    /// Text fields are only filled when empty, so a scan never erases what the user typed.
    func apply(_ result: ReceiptParser.Result) {
        guard !result.isEmpty else {
            scanErrorMessage = "No store, date or total was recognized on this receipt."
            return
        }
        var findings: [String] = []

        if let store = result.storeName {
            if storeName.isEmpty { storeName = store }
            findings.append("Store: \(store)")
        }
        if let date = result.purchaseDate {
            startDate = date
            findings.append("Purchase date: \(date.formatted(date: .abbreviated, time: .omitted))")
            // Most manufacturer warranties last one year.
            if !isEditing || endDate < date,
               let oneYearLater = Calendar.current.date(byAdding: .year, value: 1, to: date) {
                endDate = oneYearLater
                findings.append("End date set to 1 year after purchase (change it if needed)")
            }
        }
        if let total = result.total {
            let text = total.formatted(.currency(code: Locale.current.currency?.identifier ?? "CAD"))
            findings.append("Total: \(text)")
            if coverageNotes.isEmpty { coverageNotes = "Receipt total: \(text)" }
        }
        if let number = result.receiptNumber {
            if receiptNumber.isEmpty { receiptNumber = number }
            findings.append("Receipt #: \(number)")
        }
        // The warranty usually comes from the device's maker.
        if provider.isEmpty, !device.brand.isEmpty {
            provider = device.brand
            findings.append("Provider set to \(device.brand) (the device's brand)")
        }

        scanFindings = findings
    }

    var canSave: Bool {
        !provider.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && endDate >= startDate
    }

    var validationMessage: String? {
        if provider.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Enter a warranty provider."
        }
        if endDate < startDate {
            return "The end date cannot be before the start date."
        }
        return nil
    }

    init(device: Device, warranty: Warranty? = nil) {
        self.device = device
        self.warranty = warranty

        if let warranty {
            provider = warranty.provider
            startDate = warranty.startDate
            endDate = warranty.endDate
            storeName = warranty.storeName
            receiptNumber = warranty.receiptNumber
            coverageNotes = warranty.coverageNotes
            receiptImageData = warranty.receiptImageData
        }
    }

    func save(in context: ModelContext) throws {
        guard canSave else { return }

        let isNewWarranty = warranty == nil
        let target = warranty ?? Warranty(
            provider: provider.trimmingCharacters(in: .whitespacesAndNewlines),
            startDate: startDate,
            endDate: endDate
        )

        target.provider = provider.trimmingCharacters(in: .whitespacesAndNewlines)
        target.startDate = startDate
        target.endDate = endDate
        target.storeName = storeName.trimmingCharacters(in: .whitespacesAndNewlines)
        target.receiptNumber = receiptNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        target.coverageNotes = coverageNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        target.receiptImageData = receiptImageData

        if isNewWarranty {
            context.insert(target)
            target.device = device
        }

        try context.saveOrRollback()
        WarrantyReminders.schedule(for: target)
    }

    static func delete(_ warranty: Warranty, in context: ModelContext) throws {
        WarrantyReminders.cancel(for: warranty)
        context.delete(warranty)
        try context.saveOrRollback()
    }
}
