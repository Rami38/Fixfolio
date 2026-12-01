import Foundation
import SwiftData

/// One repair or maintenance event in a device's history.
@Model
final class ServiceRecord {
    var date: Date = Date.now
    var kindRaw: String = "repair"      // use `kind` in code
    var title: String = ""
    var details: String = ""            // not "description": that name clashes with CustomStringConvertible
    var serviceProvider: String = ""
    var cost: Double? = nil

    var device: Device?

    var kind: ServiceKind {
        get { ServiceKind(rawValue: kindRaw) ?? .repair }
        set { kindRaw = newValue.rawValue }
    }

    init(
        title: String,
        kind: ServiceKind = .repair,
        date: Date = .now,
        details: String = "",
        serviceProvider: String = "",
        cost: Double? = nil
    ) {
        self.title = title
        self.kindRaw = kind.rawValue
        self.date = date
        self.details = details
        self.serviceProvider = serviceProvider
        self.cost = cost
    }
}
