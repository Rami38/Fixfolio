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
    private let decimalSeparator = Locale.current.decimalSeparator ?? "."

    var isEditing: Bool { record != nil }
    var canSave: Bool { !trimmed(title).isEmpty && costValidationMessage == nil }

    var costValidationMessage: String? {
        guard !trimmed(costText).isEmpty else { return nil }
        guard let cost = parsedCost, cost.isFinite, cost >= 0 else {
            return "Enter a cost of zero or more without thousands separators."
        }
        return nil
    }

    init(device: Device, record: ServiceRecord? = nil) {
        self.device = device
        self.record = record

        if let record {
            title = record.title
            kind = record.kind
            date = record.date
            serviceProvider = record.serviceProvider
            costText = record.cost.map {
                String($0).replacingOccurrences(of: ".", with: decimalSeparator)
            } ?? ""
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
        target.cost = parsedCost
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

    private var parsedCost: Double? {
        let text = trimmed(costText)
        // A period may be a grouping separator when the locale uses another decimal separator.
        guard decimalSeparator == "." || !text.contains(".") else { return nil }

        let decimalText = text
            .replacingOccurrences(of: decimalSeparator, with: ".")
            .replacingOccurrences(of: "٫", with: ".")
        let normalized = decimalText.unicodeScalars.map { scalar -> String in
            guard scalar.properties.numericType == .decimal,
                  let digit = scalar.properties.numericValue else {
                return String(scalar)
            }
            return String(Int(digit))
        }.joined()

        return Double(normalized)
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
