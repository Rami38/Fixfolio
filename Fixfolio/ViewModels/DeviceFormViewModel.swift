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
    private let priceInput = CurrencyAmountInput()

    var isEditing: Bool { device != nil }

    var canSave: Bool { !trimmed(name).isEmpty && validationMessage == nil }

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
        target.purchasePrice = priceInput.amount(from: priceText)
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

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
