import Foundation

/// Stored in SwiftData as its raw String (see `Device.categoryRaw`).
/// Raw strings keep #Predicate filtering and future migrations simple.
enum DeviceCategory: String, CaseIterable, Identifiable {
    case phone, laptop, tablet, desktop, audio, wearable, appliance, other

    var id: String { rawValue }

    var displayName: String { rawValue.capitalized }

    /// SF Symbol name used in lists and pickers.
    var systemImage: String {
        switch self {
        case .phone: "iphone"
        case .laptop: "laptopcomputer"
        case .tablet: "ipad"
        case .desktop: "desktopcomputer"
        case .audio: "headphones"
        case .wearable: "applewatch"
        case .appliance: "washer"
        case .other: "shippingbox"
        }
    }

    /// Guesses the category from a product name read on a receipt.
    /// Order matters: "galaxy tab" is a tablet, "galaxy" alone is a phone.
    static func guess(from productName: String) -> DeviceCategory? {
        let text = productName.lowercased()
        let keywords: [(DeviceCategory, [String])] = [
            (.tablet, ["ipad", "tablet", "galaxy tab", "tablette"]),
            (.wearable, ["watch", "montre", "fitbit", "band"]),
            (.audio, ["airpods", "headphone", "earbud", "buds", "speaker", "soundbar", "écouteur", "casque", "wh-1000"]),
            (.laptop, ["macbook", "laptop", "notebook", "thinkpad", "chromebook", "portable"]),
            (.desktop, ["imac", "mac mini", "desktop", "monitor", "gaming pc", "tower", "écran"]),
            (.appliance, ["washer", "dryer", "fridge", "refrigerator", "dishwasher", "microwave", "vacuum",
                          "laveuse", "sécheuse", "réfrigérateur", "coffee", "café"]),
            (.phone, ["iphone", "phone", "galaxy", "pixel", "cellulaire", "téléphone"]),
        ]
        for (category, words) in keywords where words.contains(where: { text.contains($0) }) {
            return category
        }
        return nil
    }
}

enum ServiceKind: String, CaseIterable, Identifiable {
    case repair, maintenance

    var id: String { rawValue }

    var displayName: String { rawValue.capitalized }

    var systemImage: String {
        switch self {
        case .repair: "wrench.and.screwdriver"
        case .maintenance: "checkmark.seal"
        }
    }
}
