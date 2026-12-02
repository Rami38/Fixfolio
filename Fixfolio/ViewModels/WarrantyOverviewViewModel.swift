import Foundation
import Observation

/// Splits every warranty in the app into three groups for the Warranties tab.
@Observable
final class WarrantyOverviewViewModel {
    /// "Expiring soon" means ending within this many days.
    static let soonThreshold = 30

    struct Groups {
        var expiringSoon: [Warranty] = []
        var active: [Warranty] = []
        var expired: [Warranty] = []
    }

    /// `warranties` should already be sorted by end date (the @Query does that).
    func groups(from warranties: [Warranty]) -> Groups {
        var groups = Groups()
        for warranty in warranties where warranty.device != nil {
            if !warranty.isActive {
                groups.expired.append(warranty)
            } else if warranty.daysRemaining <= Self.soonThreshold {
                groups.expiringSoon.append(warranty)
            } else {
                groups.active.append(warranty)
            }
        }
        groups.expired.reverse()   // most recently expired first
        return groups
    }
}
