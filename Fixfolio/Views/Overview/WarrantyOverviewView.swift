import SwiftData
import SwiftUI

/// Warranties tab: every warranty of every device, grouped by status.
/// Tapping one opens that device's detail screen.
struct WarrantyOverviewView: View {
    @Query(sort: \Warranty.endDate) private var warranties: [Warranty]
    @State private var viewModel = WarrantyOverviewViewModel()

    var body: some View {
        let groups = viewModel.groups(from: warranties)

        NavigationStack {
            List {
                warrantySection("Expiring within \(WarrantyOverviewViewModel.soonThreshold) days", groups.expiringSoon)
                warrantySection("Active", groups.active)
                warrantySection("Expired", groups.expired)
            }
            .overlay {
                if warranties.isEmpty {
                    ContentUnavailableView(
                        "No Warranties",
                        systemImage: "checkmark.shield",
                        description: Text("Add a warranty from a device's detail screen.")
                    )
                }
            }
            .navigationTitle("Warranties")
            .navigationDestination(for: Device.self) { device in
                DeviceDetailView(device: device)
            }
        }
    }

    @ViewBuilder
    private func warrantySection(_ title: String, _ items: [Warranty]) -> some View {
        if !items.isEmpty {
            Section(title) {
                ForEach(items) { warranty in
                    if let device = warranty.device {
                        NavigationLink(value: device) {
                            WarrantyOverviewRow(warranty: warranty, device: device)
                        }
                    }
                }
            }
        }
    }
}

private struct WarrantyOverviewRow: View {
    let warranty: Warranty
    let device: Device

    private var statusText: String {
        if !warranty.isActive { return "Expired" }
        if warranty.daysRemaining == 0 { return "Ends today" }
        return "\(warranty.daysRemaining) days left"
    }

    private var statusColor: Color {
        if !warranty.isActive { return .red }
        if warranty.daysRemaining <= WarrantyOverviewViewModel.soonThreshold { return .orange }
        return .secondary
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: device.category.systemImage)
                .foregroundStyle(.tint)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(device.name)
                Text("\(warranty.provider) · until \(warranty.endDate.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(statusText)
                .font(.caption.bold())
                .foregroundStyle(statusColor)
        }
    }
}

#Preview {
    WarrantyOverviewView()
        .modelContainer(PreviewData().container)
}
