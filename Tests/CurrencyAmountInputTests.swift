import Foundation

@main
struct CurrencyAmountInputTests {
    static func main() {
        let english = CurrencyAmountInput(locale: Locale(identifier: "en_CA"))
        let french = CurrencyAmountInput(locale: Locale(identifier: "fr_CA"))
        let arabic = CurrencyAmountInput(locale: Locale(identifier: "ar_EG"))

        precondition(english.amount(from: "12.34") == 12.34, "English decimal input should parse.")
        precondition(french.amount(from: "12,34") == 12.34, "French decimal input should parse.")
        precondition(arabic.amount(from: "١٢٫٣٤") == 12.34, "Arabic-Indic decimal input should parse.")
        precondition(english.amount(from: "١٢٫٣٤") == 12.34, "Pasted Arabic-Indic input should parse.")

        for input in ["1,234", "١٬٢٣٤", "-1", "inf", "nan", "12..34"] {
            precondition(!english.isValid(input), "The input \(input) should be rejected.")
        }
        precondition(!french.isValid("1.234"), "A period should not be accepted as a grouping separator.")
        precondition(english.isValid("  "), "A blank amount should be valid.")
        precondition(english.amount(from: "  ") == nil, "A blank amount should store no value.")
        precondition(english.amount(from: "0") == 0, "A zero amount should be valid.")

        let savedAmount = 12.3456789
        let frenchDraft = french.editingText(for: savedAmount)
        precondition(french.amount(from: frenchDraft) == savedAmount, "Editing must preserve a stored amount.")

        print("Currency amount input checks passed.")
    }
}
