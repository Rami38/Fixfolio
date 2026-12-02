import Foundation

/// Turns the lines of text read from a receipt photo into useful fields.
/// Pure Foundation (no Vision, no UI), so it can be tested on its own.
struct ReceiptParser {
    /// The most expensive product line, e.g. "IPHONE 15 PRO 128GB  1,399.00".
    struct Item: Equatable {
        var name: String
        var price: Double
    }

    struct Result: Equatable {
        var storeName: String?
        var purchaseDate: Date?
        var total: Double?
        var receiptNumber: String?
        var mainItem: Item?
        var brand: String?

        var isEmpty: Bool {
            storeName == nil && purchaseDate == nil && total == nil
                && receiptNumber == nil && mainItem == nil && brand == nil
        }
    }

    /// `lines` are in reading order, top of the receipt first.
    static func parse(_ lines: [String], now: Date = .now) -> Result {
        let cleaned = lines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let item = mainItem(in: cleaned)

        return Result(
            storeName: storeName(in: cleaned),
            purchaseDate: purchaseDate(in: cleaned, now: now),
            total: total(in: cleaned),
            receiptNumber: receiptNumber(in: cleaned),
            mainItem: item,
            brand: brand(in: (item.map { [$0.name] } ?? []) + cleaned)
        )
    }

    // MARK: - Main item and brand

    /// Lines that hold money but are not products.
    private static let nonProductWords = [
        "total", "sub", "sous", "tax", "tps", "tvq", "gst", "qst", "pst", "hst",
        "visa", "mastercard", "amex", "debit", "débit", "credit", "crédit", "interac",
        "cash", "comptant", "change", "monnaie", "balance", "payment", "paiement",
        "discount", "rabais", "savings", "économie", "tip", "pourboire",
    ]

    /// The line with the highest price that looks like a product (has a name, isn't a total or payment).
    static func mainItem(in lines: [String]) -> Item? {
        var best: Item?
        for line in lines {
            let lower = line.lowercased()
            guard !nonProductWords.contains(where: { lower.contains($0) }),
                  let price = amounts(in: line).last else { continue }

            let name = productName(from: line)
            guard name.filter(\.isLetter).count >= 3 else { continue }
            if price > (best?.price ?? 0) {
                best = Item(name: name, price: price)
            }
        }
        return best
    }

    /// "IPHONE 15 PRO 128GB 1,399.00 $" → "IPHONE 15 PRO 128GB"
    private static func productName(from line: String) -> String {
        let pattern = #"(?<!\d)(\d{1,3}(?:[ ,.]\d{3})+|\d+)[.,](\d{2})(?!\d)"#
        let withoutPrices = (try? NSRegularExpression(pattern: pattern))?
            .stringByReplacingMatches(
                in: line,
                range: NSRange(location: 0, length: (line as NSString).length),
                withTemplate: ""
            ) ?? line
        return withoutPrices
            .components(separatedBy: .whitespaces)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .trimmingCharacters(in: CharacterSet(charactersIn: "$€£@=*- ").union(.whitespaces))
    }

    /// Known brands, matched as whole words. Product names also point to their maker.
    private static let brands = [
        "Apple", "Samsung", "Sony", "LG", "Google", "Microsoft", "Dell", "HP", "Lenovo",
        "Asus", "Acer", "Bose", "Beats", "JBL", "Nintendo", "Canon", "Nikon", "Dyson",
        "Whirlpool", "Bosch", "Garmin", "Fitbit", "Logitech", "Razer", "OnePlus",
        "Xiaomi", "Huawei", "Panasonic", "Philips", "Frigidaire", "Sennheiser", "GoPro",
    ]
    private static let productBrands = [
        "iphone": "Apple", "ipad": "Apple", "macbook": "Apple", "imac": "Apple",
        "airpods": "Apple", "galaxy": "Samsung", "pixel": "Google", "surface": "Microsoft",
        "xbox": "Microsoft", "playstation": "Sony", "thinkpad": "Lenovo", "switch": "Nintendo",
    ]

    static func brand(in lines: [String]) -> String? {
        for line in lines {
            for brand in brands where containsWord(brand, in: line) {
                return brand
            }
            for (product, brand) in productBrands where containsWord(product, in: line) {
                return brand
            }
        }
        return nil
    }

    private static func containsWord(_ word: String, in line: String) -> Bool {
        let pattern = "\\b" + NSRegularExpression.escapedPattern(for: word) + "\\b"
        return line.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    // MARK: - Store name

    /// The first line near the top that is mostly letters (the store's header).
    static func storeName(in lines: [String]) -> String? {
        let skipWords = ["receipt", "reçu", "welcome", "bienvenue", "invoice", "facture"]
        for line in lines.prefix(5) {
            let letters = line.filter(\.isLetter).count
            let nonSpaces = line.filter { !$0.isWhitespace }.count
            let lower = line.lowercased()
            guard letters >= 3,
                  Double(letters) / Double(max(nonSpaces, 1)) >= 0.6,
                  line.count <= 40,
                  !skipWords.contains(where: { lower.contains($0) }) else { continue }
            return line
        }
        return nil
    }

    // MARK: - Total

    /// The amount on the last "TOTAL" line (not subtotal or tax).
    /// Falls back to the largest amount on the receipt.
    static func total(in lines: [String]) -> Double? {
        let totalWords = ["total", "montant", "amount due", "balance due", "à payer", "a payer"]
        let excludedWords = ["sub", "sous", "tax", "tps", "tvq", "gst", "pst", "hst", "savings", "items"]

        for (index, line) in lines.enumerated().reversed() {
            let lower = line.lowercased()
            guard totalWords.contains(where: { lower.contains($0) }),
                  !excludedWords.contains(where: { lower.contains($0) }) else { continue }

            if let amount = amounts(in: line).last {
                return amount
            }
            // Label and amount sometimes end up on separate lines.
            if index + 1 < lines.count, let amount = amounts(in: lines[index + 1]).first {
                return amount
            }
        }
        return lines.flatMap(amounts(in:)).max()
    }

    /// Money amounts in a line: "129.99", "$1,299.99", "1 299,99 $", "1.299,99".
    static func amounts(in line: String) -> [Double] {
        let pattern = #"(?<!\d)(\d{1,3}(?:[ ,.]\d{3})+|\d+)[.,](\d{2})(?!\d)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let text = line as NSString

        return regex.matches(in: line, range: NSRange(location: 0, length: text.length)).compactMap { match in
            let wholePart = text.substring(with: match.range(at: 1)).filter(\.isNumber)
            let cents = text.substring(with: match.range(at: 2))
            return Double("\(wholePart).\(cents)")
        }
    }

    // MARK: - Date

    /// The first real calendar date on the receipt (not a time on its own),
    /// no later than tomorrow and no older than 20 years.
    static func purchaseDate(in lines: [String], now: Date) -> Date? {
        let calendar = Calendar.current
        let latest = calendar.date(byAdding: .day, value: 1, to: now) ?? now
        let earliest = calendar.date(byAdding: .year, value: -20, to: now) ?? now
        let isPlausible = { (date: Date) in date <= latest && date >= earliest }

        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        // "28/11/2026", "2026-11-28", "11.28.26" — or a line containing a month name.
        let numericDate = try? NSRegularExpression(pattern: #"\d{1,4}[/\-.]\d{1,2}[/\-.]\d{2,4}"#)

        for line in lines {
            let text = line as NSString
            let fullRange = NSRange(location: 0, length: text.length)

            for match in detector?.matches(in: line, range: fullRange) ?? [] {
                guard let date = match.date, isPlausible(date) else { continue }
                let matched = text.substring(with: match.range)
                let looksLikeDate = matched.contains(where: \.isLetter)
                    || numericDate?.firstMatch(in: matched, range: NSRange(location: 0, length: (matched as NSString).length)) != nil
                if looksLikeDate { return date }
            }

            // Fallback for ISO dates the detector might miss: 2026-11-28.
            if let date = isoDate(in: line), isPlausible(date) {
                return date
            }
        }
        return nil
    }

    private static func isoDate(in line: String) -> Date? {
        guard let regex = try? NSRegularExpression(pattern: #"(\d{4})-(\d{2})-(\d{2})"#),
              let match = regex.firstMatch(in: line, range: NSRange(location: 0, length: (line as NSString).length))
        else { return nil }

        let text = line as NSString
        var components = DateComponents()
        components.year = Int(text.substring(with: match.range(at: 1)))
        components.month = Int(text.substring(with: match.range(at: 2)))
        components.day = Int(text.substring(with: match.range(at: 3)))
        return Calendar.current.date(from: components)
    }

    // MARK: - Receipt number

    /// "Receipt #: 004512", "Invoice No. INV-2231", "Trans: 88213", "Facture no 7781".
    static func receiptNumber(in lines: [String]) -> String? {
        let pattern = #"\b(?:receipt|invoice|order|transaction|trans|reçu|facture|ticket)\b[^A-Za-z0-9]{0,4}(?:no\.?|number|num|nº)?[^A-Za-z0-9]{0,4}([A-Za-z0-9][A-Za-z0-9-]{3,})"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }

        for line in lines {
            let text = line as NSString
            for match in regex.matches(in: line, range: NSRange(location: 0, length: text.length)) {
                let candidate = text.substring(with: match.range(at: 1))
                if candidate.contains(where: \.isNumber) {
                    return candidate
                }
            }
        }
        return nil
    }
}
