import Foundation
import Observation
import SwiftData

/// Holds the draft so dismissing the form leaves the stored record unchanged.
@MainActor
@Observable
final class ServiceRecordFormViewModel {
    static let dateFormat: Date.FormatStyle = .dateTime.year().month(.abbreviated).day()

    var title = ""
    var kind: ServiceKind = .repair
    var date = Date.now
    var serviceProvider = ""
    var costText = ""
    var details = ""

    private let device: Device
    private let record: ServiceRecord?
    private let costInput = CurrencyAmountInput()

    var isEditing: Bool { record != nil }
    var canSave: Bool { !trimmed(title).isEmpty && costValidationMessage == nil }

    var costValidationMessage: String? {
        costInput.isValid(costText) ? nil : "Enter a cost of zero or more without thousands separators."
    }

    init(device: Device, record: ServiceRecord? = nil) {
        self.device = device
        self.record = record

        if let record {
            title = record.title
            kind = record.kind
            date = record.date
            serviceProvider = record.serviceProvider
            costText = costInput.editingText(for: record.cost)
            details = record.details
        }
    }

    func save(in context: ModelContext) throws {
        guard canSave else { return }

        let savedTitle = trimmed(title)
        let target = record ?? ServiceRecord(title: savedTitle)
        target.title = savedTitle
        target.kind = kind
        target.date = date
        target.serviceProvider = trimmed(serviceProvider)
        target.cost = costInput.amount(from: costText)
        target.details = trimmed(details)

        if record == nil {
            context.insert(target)
            target.device = device
        }
        try Self.persistChanges(in: context)
    }

    static func delete(_ record: ServiceRecord, in context: ModelContext) throws {
        context.delete(record)
        try persistChanges(in: context)
    }

    static func costFormat(for locale: Locale) -> FloatingPointFormatStyle<Double>.Currency {
        .currency(code: locale.currency?.identifier ?? "CAD").locale(locale)
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func persistChanges(in context: ModelContext) throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
