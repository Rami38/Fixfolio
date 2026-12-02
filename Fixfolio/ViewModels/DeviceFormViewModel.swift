import Foundation
import Observation
import SwiftData

/// Draft state for DeviceFormView. One form handles both create (device == nil)
/// and edit. Nothing touches the database until save().
@Observable
final class DeviceFormViewModel {
    var name = ""
    var brand = ""
    var modelName = ""
    var serialNumber = ""
    var category: DeviceCategory = .other
    var purchaseDate = Date.now
    /// Kept as text: a number TextField only updates its value when you press
    /// Return, and the decimal keypad has no Return key.
    var priceText = ""
    var notes = ""
    var photoData: Data?

    // Quick add from receipt (new devices only)
    var receiptImageData: Data?
    var addWarrantyFromReceipt = true
    var isScanning = false
    var scanFindings: [String] = []
    var scanErrorMessage: String?
    private var receiptStoreName = ""
    private var receiptNumber = ""

    private let device: Device?
    private let priceInput = CurrencyAmountInput()

    var isEditing: Bool { device != nil }

    var canSave: Bool { !trimmed(name).isEmpty && validationMessage == nil && !isScanning }

    var validationMessage: String? {
        priceInput.isValid(priceText) ? nil : "Enter a price of zero or more without thousands separators."
    }

    init(device: Device? = nil) {
        self.device = device

        if let device {
            name = device.name
            brand = device.brand
            modelName = device.modelName
            serialNumber = device.serialNumber
            category = device.category
            purchaseDate = device.purchaseDate
            priceText = priceInput.editingText(for: device.purchasePrice)
            notes = device.notes
            photoData = device.photoData
        }
    }

    // MARK: - Receipt scanning

    /// Reads a receipt with on-device AI and fills the device fields from it.
    @MainActor
    func scanReceipt(_ data: Data) async {
        guard !isScanning else { return }
        receiptImageData = data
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

    /// Fills only empty text fields, so a scan never erases what the user typed.
    func apply(_ result: ReceiptParser.Result) {
        guard !result.isEmpty else {
            scanErrorMessage = "Nothing useful was recognized on this receipt."
            return
        }
        var findings: [String] = []

        if let item = result.mainItem {
            if trimmed(name).isEmpty { name = item.name }
            if trimmed(priceText).isEmpty { priceText = priceInput.editingText(for: item.price) }
            findings.append("Product: \(item.name)")
            findings.append("Price: \(item.price.formatted(.currency(code: Locale.current.currency?.identifier ?? "CAD")))")
        } else if let total = result.total, trimmed(priceText).isEmpty {
            priceText = priceInput.editingText(for: total)
            findings.append("Price (receipt total): \(total.formatted(.currency(code: Locale.current.currency?.identifier ?? "CAD")))")
        }

        if let foundBrand = result.brand {
            if trimmed(brand).isEmpty { brand = foundBrand }
            findings.append("Brand: \(foundBrand)")
        }

        let productText = [result.mainItem?.name, result.brand].compactMap { $0 }.joined(separator: " ")
        if let guessed = DeviceCategory.guess(from: productText) {
            category = guessed
            findings.append("Category: \(guessed.displayName)")
        }

        if let date = result.purchaseDate {
            purchaseDate = date
            findings.append("Purchased: \(date.formatted(date: .abbreviated, time: .omitted))")
        }

        receiptStoreName = result.storeName ?? ""
        receiptNumber = result.receiptNumber ?? ""
        if let store = result.storeName { findings.append("Store: \(store)") }

        scanFindings = findings
    }

    // MARK: - Save

    func save(in context: ModelContext) throws {
        guard canSave else { return }

        let target = device ?? Device(name: trimmed(name))
        target.name = trimmed(name)
        target.brand = trimmed(brand)
        target.modelName = trimmed(modelName)
        target.serialNumber = trimmed(serialNumber)
        target.category = category
        target.purchaseDate = purchaseDate
        target.purchasePrice = priceInput.amount(from: priceText)
        target.notes = trimmed(notes)
        target.photoData = photoData

        var newWarranty: Warranty?
        if device == nil {
            context.insert(target)

            // The scanned receipt becomes a 1-year warranty with the receipt attached.
            if addWarrantyFromReceipt, let receipt = receiptImageData,
               let endDate = Calendar.current.date(byAdding: .year, value: 1, to: purchaseDate) {
                let warranty = Warranty(
                    provider: target.brand.isEmpty ? (receiptStoreName.isEmpty ? "Manufacturer" : receiptStoreName) : target.brand,
                    startDate: purchaseDate,
                    endDate: endDate,
                    coverageNotes: "Standard 1-year warranty (added from the receipt scan).",
                    storeName: receiptStoreName,
                    receiptNumber: receiptNumber,
                    receiptImageData: receipt
                )
                context.insert(warranty)
                warranty.device = target
                newWarranty = warranty
            }
        }

        try context.saveOrRollback()
        if let newWarranty {
            WarrantyReminders.schedule(for: newWarranty)
        }
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
