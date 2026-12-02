import Foundation

/// Run by the iOS Build workflow (see "Check receipt parser").
/// Compiled together with Fixfolio/Utilities/ReceiptParser.swift only.
@main
struct ReceiptParserTests {
    static func main() {
        let calendar = Calendar.current
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 2))!

        func sameDay(_ date: Date?, _ year: Int, _ month: Int, _ day: Int) -> Bool {
            guard let date else { return false }
            let parts = calendar.dateComponents([.year, .month, .day], from: date)
            return parts.year == year && parts.month == month && parts.day == day
        }

        // A typical English receipt.
        let english = ReceiptParser.parse([
            "BEST ELECTRONICS",
            "123 Main Street, Montreal",
            "Receipt #: 0045127",
            "Nov 28, 2026 2:32 PM",
            "USB-C Charger 29.99",
            "Headphones 199.00",
            "Subtotal 228.99",
            "GST 11.45",
            "QST 22.84",
            "TOTAL $263.28",
            "VISA 263.28",
        ], now: now)
        precondition(english.storeName == "BEST ELECTRONICS", "store: \(String(describing: english.storeName))")
        precondition(english.total == 263.28, "total: \(String(describing: english.total))")
        precondition(english.receiptNumber == "0045127", "receipt #: \(String(describing: english.receiptNumber))")
        precondition(sameDay(english.purchaseDate, 2026, 11, 28), "date: \(String(describing: english.purchaseDate))")

        // A French receipt, total label and amount on separate lines, ISO date.
        let french = ReceiptParser.parse([
            "Bienvenue",
            "Boutique Techno",
            "Facture no 7781",
            "2026-10-15 09:12",
            "Sous-total 1 099,00",
            "TPS 54,95",
            "TOTAL",
            "1 263,60 $",
        ], now: now)
        precondition(french.storeName == "Boutique Techno", "fr store: \(String(describing: french.storeName))")
        precondition(french.total == 1263.60, "fr total: \(String(describing: french.total))")
        precondition(french.receiptNumber == "7781", "fr receipt #: \(String(describing: french.receiptNumber))")
        precondition(sameDay(french.purchaseDate, 2026, 10, 15), "fr date: \(String(describing: french.purchaseDate))")

        // Main product and brand.
        precondition(english.mainItem == ReceiptParser.Item(name: "Headphones", price: 199.00),
                     "item: \(String(describing: english.mainItem))")
        precondition(english.brand == nil, "brand: \(String(describing: english.brand))")
        precondition(french.mainItem == nil, "fr item: \(String(describing: french.mainItem))")

        let apple = ReceiptParser.parse([
            "Apple Store Sainte-Catherine",
            "Nov 20, 2026",
            "IPHONE 15 PRO 128GB 1,399.00",
            "APPLECARE+ 229.00",
            "Subtotal 1,628.00",
            "TOTAL 1,871.70",
        ], now: now)
        precondition(apple.mainItem == ReceiptParser.Item(name: "IPHONE 15 PRO 128GB", price: 1399.00),
                     "apple item: \(String(describing: apple.mainItem))")
        precondition(apple.brand == "Apple", "apple brand: \(String(describing: apple.brand))")
        precondition(apple.total == 1871.70, "apple total: \(String(describing: apple.total))")
        precondition(ReceiptParser.brand(in: ["USB-C CHARGER"]) == nil, "no brand inside other words")
        precondition(ReceiptParser.brand(in: ["Samsung Galaxy S24"]) == "Samsung")

        // Amount formats.
        precondition(ReceiptParser.amounts(in: "$1,299.99") == [1299.99])
        precondition(ReceiptParser.amounts(in: "1.299,99 €") == [1299.99])
        precondition(ReceiptParser.amounts(in: "Qty 2 @ 4.50 = 9.00") == [4.50, 9.00])
        precondition(ReceiptParser.amounts(in: "Tel 514-555-0199").isEmpty)

        // A time alone is not a purchase date; nothing readable gives an empty result.
        precondition(ReceiptParser.parse(["14:32"], now: now).purchaseDate == nil)
        precondition(ReceiptParser.parse(["***", "----"], now: now).isEmpty)

        print("Receipt parser checks passed.")
    }
}
