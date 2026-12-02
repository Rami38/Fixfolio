import Charts
import SwiftData
import SwiftUI
import UIKit

/// Dashboard tab: totals, warranty coverage, next expiry and a spending chart.
struct DashboardView: View {
    @Environment(\.locale) private var locale
    @Query(sort: \Device.name) private var devices: [Device]

    private var currency: FloatingPointFormatStyle<Double>.Currency {
        ServiceRecordFormViewModel.costFormat(for: locale)
    }

    var body: some View {
        let summary = DashboardViewModel(devices: devices)

        NavigationStack {
            List {
                Section {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(
                            title: "Devices",
                            value: "\(summary.deviceCount)",
                            systemImage: "laptopcomputer.and.iphone",
                            color: .indigo
                        )
                        StatCard(
                            title: "Under warranty",
                            value: "\(summary.coveredDeviceCount) of \(summary.deviceCount)",
                            systemImage: "checkmark.shield",
                            color: .green
                        )
                        StatCard(
                            title: "Spent on devices",
                            value: summary.totalPurchaseCost.formatted(currency),
                            systemImage: "cart",
                            color: .blue
                        )
                        StatCard(
                            title: "Spent on service (\(summary.serviceRecordCount))",
                            value: summary.totalServiceCost.formatted(currency),
                            systemImage: "wrench.and.screwdriver",
                            color: .orange
                        )
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                if let warranty = summary.nextExpiringWarranty, let device = warranty.device {
                    Section("Next warranty to expire") {
                        NavigationLink(value: device) {
                            LabeledContent {
                                Text(warranty.daysRemaining == 0 ? "Today" : "\(warranty.daysRemaining) days")
                                    .foregroundStyle(
                                        warranty.daysRemaining <= WarrantyOverviewViewModel.soonThreshold
                                            ? Color.orange : Color.secondary
                                    )
                            } label: {
                                HStack(spacing: 12) {
                                    DeviceIconView(device: device, size: 36)
                                    Text(device.name)
                                }
                            }
                        }
                    }
                }

                if !summary.spendingPoints.isEmpty {
                    Section("Spending by category") {
                        Chart(summary.spendingPoints) { point in
                            BarMark(
                                x: .value("Amount", point.amount),
                                y: .value("Category", point.category)
                            )
                            .foregroundStyle(by: .value("Type", point.type))
                            .cornerRadius(4)
                        }
                        .chartForegroundStyleScale(["Purchase": Color.indigo, "Service": Color.orange])
                        .chartXAxis {
                            AxisMarks { value in
                                AxisGridLine()
                                AxisValueLabel {
                                    if let amount = value.as(Double.self) {
                                        Text(amount, format: currency.precision(.fractionLength(0)))
                                    }
                                }
                            }
                        }
                        .frame(height: CGFloat(summary.chartCategoryCount) * 40 + 60)
                        .padding(.vertical, 8)
                    }
                }
            }
            .overlay {
                if devices.isEmpty {
                    ContentUnavailableView(
                        "Nothing to Show Yet",
                        systemImage: "chart.bar.xaxis",
                        description: Text("Add devices, warranties and repairs to see your totals here.")
                    )
                }
            }
            .navigationTitle("Dashboard")
            .navigationDestination(for: Device.self) { device in
                DeviceDetailView(device: device)
            }
        }
    }
}

/// One tile in the dashboard grid.
private struct StatCard: View {
    let title: String
    let value: String
    let systemImage: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            Text(value)
                .font(.title3.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#Preview {
    DashboardView()
        .modelContainer(PreviewData().container)
}
