import Foundation

/// Converts the ungrouped, optional amounts entered in the device and service forms.
struct CurrencyAmountInput {
    private let decimalSeparator: String

    init(locale: Locale = .current) {
        decimalSeparator = locale.decimalSeparator ?? "."
    }

    func editingText(for amount: Double?) -> String {
        amount.map { String($0).replacingOccurrences(of: ".", with: decimalSeparator) } ?? ""
    }

    func isValid(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || amount(from: text) != nil
    }

    func amount(from input: String) -> Double? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        // A period may be a grouping separator when the locale uses another decimal separator.
        guard decimalSeparator == "." || !text.contains(".") else { return nil }

        let decimalText = text
            .replacingOccurrences(of: decimalSeparator, with: ".")
            .replacingOccurrences(of: "\u{066B}", with: ".") // Arabic decimal separator
        let normalized = decimalText.unicodeScalars.map { scalar -> String in
            guard scalar.properties.numericType == .decimal,
                  let digit = scalar.properties.numericValue else {
                return String(scalar)
            }
            return String(Int(digit))
        }.joined()

        guard let amount = Double(normalized), amount.isFinite, amount >= 0 else { return nil }
        return amount
    }
}
