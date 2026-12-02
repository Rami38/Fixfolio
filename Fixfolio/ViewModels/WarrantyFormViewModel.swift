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

        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    static func delete(_ warranty: Warranty, in context: ModelContext) throws {
        context.delete(warranty)
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
