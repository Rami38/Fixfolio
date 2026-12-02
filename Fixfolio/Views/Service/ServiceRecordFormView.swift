import SwiftData
import SwiftUI

struct ServiceRecordFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var viewModel: ServiceRecordFormViewModel
    @State private var saveErrorMessage: String?

    init(device: Device, record: ServiceRecord? = nil) {
        _viewModel = State(initialValue: ServiceRecordFormViewModel(device: device, record: record))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title (required)", text: $viewModel.title)
                    Picker("Service type", selection: $viewModel.kind) {
                        ForEach(ServiceKind.allCases) { kind in
                            Text(kind.displayName).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)

                    DatePicker("Date", selection: $viewModel.date, displayedComponents: .date)
                    TextField("Service provider", text: $viewModel.serviceProvider)
                    TextField("Cost (optional)", text: $viewModel.costText)
                        .keyboardType(.decimalPad)
                } footer: {
                    if let message = viewModel.costValidationMessage {
                        Text(message).foregroundStyle(.red)
                    }
                }

                Section("Details") {
                    TextField("Notes about this service", text: $viewModel.details, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle(viewModel.isEditing ? "Edit Service Record" : "New Service Record")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!viewModel.canSave)
                }
            }
            .alert(
                "Couldn't Save Record",
                isPresented: Binding(
                    get: { saveErrorMessage != nil },
                    set: { if !$0 { saveErrorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { saveErrorMessage = nil }
            } message: {
                Text(saveErrorMessage ?? "")
            }
        }
    }

    private func save() {
        do {
            try viewModel.save(in: context)
            dismiss()
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}
