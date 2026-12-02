import Foundation
import SwiftData
import SwiftUI

/// Embedded in DeviceDetailView. Owner: Dev C.
struct ServiceSection: View {
    @Environment(\.modelContext) private var context
    @Environment(\.locale) private var locale
    @State private var isAddingRecord = false
    @State private var selectedRecord: ServiceRecord?
    @State private var deleteErrorMessage: String?

    let device: Device

    init(device: Device) {
        self.device = device
    }

    private var currencyFormat: FloatingPointFormatStyle<Double>.Currency {
        ServiceRecordFormViewModel.costFormat(for: locale)
    }

    var body: some View {
        let records = device.serviceRecords.sorted { $0.date > $1.date }
        let totalCost = records.compactMap(\.cost).reduce(0, +)

        Section("Repair & Maintenance") {
            if records.isEmpty {
                Text("No service history yet")
                    .foregroundStyle(.secondary)
            }

            ForEach(records) { record in
                recordRow(record)
            }

            LabeledContent("Total service cost") {
                Text(totalCost, format: currencyFormat)
            }

            Button("Add Record", systemImage: "plus") {
                isAddingRecord = true
            }
        }
        .sheet(isPresented: $isAddingRecord) {
            ServiceRecordFormView(device: device)
        }
        .sheet(item: $selectedRecord) { record in
            ServiceRecordFormView(device: device, record: record)
        }
        .alert(
            "Couldn't Delete Record",
            isPresented: Binding(
                get: { deleteErrorMessage != nil },
                set: { if !$0 { deleteErrorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { deleteErrorMessage = nil }
        } message: {
            Text(deleteErrorMessage ?? "")
        }
    }

    private func recordRow(_ record: ServiceRecord) -> some View {
        Button {
            selectedRecord = record
        } label: {
            HStack(spacing: 12) {
                Image(systemName: record.kind.systemImage)
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(record.title)
                    Text("\(record.kind.displayName) · \(record.date, format: .dateTime.year().month(.abbreviated).day())")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                if let cost = record.cost {
                    Text(cost, format: currencyFormat)
                        .foregroundStyle(.secondary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the service record editor")
        .swipeActions {
            Button(role: .destructive) {
                delete(record)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private func delete(_ record: ServiceRecord) {
        do {
            try ServiceRecordFormViewModel.delete(record, in: context)
        } catch {
            deleteErrorMessage = error.localizedDescription
        }
    }
}

#Preview("Service History") {
    let sample = PreviewData()
    NavigationStack {
        List {
            ServiceSection(device: sample.phone)
        }
        .navigationTitle(sample.phone.name)
    }
    .modelContainer(sample.container)
}
