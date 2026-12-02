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

    private let device: Device?

    var isEditing: Bool { device != nil }

    var canSave: Bool { !trimmed(name).isEmpty && isPriceValid }

    var validationMessage: String? {
        if !isPriceValid {
            return "Enter a valid price, for example 1299.99"
        }
        return nil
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
            priceText = device.purchasePrice.map { String(format: "%.2f", $0) } ?? ""
            notes = device.notes
        }
    }

    func save(in context: ModelContext) throws {
        guard canSave else { return }

        let target = device ?? Device(name: trimmed(name))
        target.name = trimmed(name)
        target.brand = trimmed(brand)
        target.modelName = trimmed(modelName)
        target.serialNumber = trimmed(serialNumber)
        target.category = category
        target.purchaseDate = purchaseDate
        target.purchasePrice = parsedPrice
        target.notes = trimmed(notes)

        if device == nil {
            context.insert(target)
        }

        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    // MARK: - Helpers

    /// Empty text means "no price". Accepts "1299.99" and "1299,99" (French keyboards).
    private var parsedPrice: Double? {
        let cleaned = trimmed(priceText).replacingOccurrences(of: ",", with: ".")
        return cleaned.isEmpty ? nil : Double(cleaned)
    }

    private var isPriceValid: Bool {
        if trimmed(priceText).isEmpty { return true }
        guard let price = parsedPrice else { return false }
        return price >= 0
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
