import SwiftUI

/// Embedded in DeviceDetailView. Owner: Dev B.
struct WarrantySection: View {
    let device: Device

    var body: some View {
        Section("Warranties") {
            if device.warranties.isEmpty {
                Text("No warranties yet").foregroundStyle(.secondary)
            }
            ForEach(device.warranties.sorted { $0.endDate > $1.endDate }) { warranty in
                VStack(alignment: .leading) {
                    Text(warranty.provider)
                    Text(warranty.isActive ? "\(warranty.daysRemaining) days left" : "Expired")
                        .font(.caption)
                        .foregroundStyle(warranty.isActive ? Color.secondary : Color.red)
                }
            }
            // TODO(Dev B): "Add Warranty" button -> WarrantyFormView sheet; tap row -> edit sheet; swipe delete
        }
    }
}
