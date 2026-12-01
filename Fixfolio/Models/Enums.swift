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
