import SwiftData
import SwiftUI

/// Sheet for creating a device (`device: nil`) or editing one.
struct DeviceFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var viewModel: DeviceFormViewModel
    @State private var errorMessage: String?

    init(device: Device? = nil) {
        _viewModel = State(initialValue: DeviceFormViewModel(device: device))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Device") {
                    TextField("Name (e.g. My iPhone)", text: $viewModel.name)
                    Picker("Category", selection: $viewModel.category) {
                        ForEach(DeviceCategory.allCases) { category in
                            Label(category.displayName, systemImage: category.systemImage)
                                .tag(category)
                        }
                    }
                    TextField("Brand", text: $viewModel.brand)
                    TextField("Model", text: $viewModel.modelName)
                    TextField("Serial number", text: $viewModel.serialNumber)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                }

                Section {
                    DatePicker(
                        "Purchase date",
                        selection: $viewModel.purchaseDate,
                        in: ...Date.now,
                        displayedComponents: .date
                    )
                    TextField("Price (optional)", text: $viewModel.priceText)
                        .keyboardType(.decimalPad)
                } header: {
                    Text("Purchase")
                } footer: {
                    if let message = viewModel.validationMessage {
                        Text(message).foregroundStyle(.red)
                    }
                }

                Section("Notes") {
                    TextField("Notes", text: $viewModel.notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle(viewModel.isEditing ? "Edit Device" : "New Device")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            try viewModel.save(in: context)
                            dismiss()
                        } catch {
                            errorMessage = "The device could not be saved. \(error.localizedDescription)"
                        }
                    }
                    .disabled(!viewModel.canSave)
                }
            }
            .alert(
                "Device",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }
}

#Preview {
    DeviceFormView()
        .modelContainer(for: Device.self, inMemory: true)
}
