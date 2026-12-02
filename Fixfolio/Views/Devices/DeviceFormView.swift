import PhotosUI
import SwiftData
import SwiftUI

/// Sheet for creating a device (`device: nil`) or editing one.
struct DeviceFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var viewModel: DeviceFormViewModel
    @State private var errorMessage: String?
    @State private var photoItem: PhotosPickerItem?
    @State private var receiptItem: PhotosPickerItem?

    init(device: Device? = nil) {
        _viewModel = State(initialValue: DeviceFormViewModel(device: device))
    }

    var body: some View {
        NavigationStack {
            Form {
                if !viewModel.isEditing {
                    receiptSection
                }

                photoSection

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
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task { await loadPhoto(item) }
            }
            .onChange(of: receiptItem) { _, item in
                guard let item else { return }
                Task { await scanReceipt(item) }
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

    // MARK: - Sections

    /// New devices only: pick a receipt photo and let on-device AI fill the form.
    private var receiptSection: some View {
        Section {
            PhotosPicker(selection: $receiptItem, matching: .images) {
                Label(
                    viewModel.receiptImageData == nil ? "Scan a Receipt" : "Scan Another Receipt",
                    systemImage: "doc.text.viewfinder"
                )
            }
            .disabled(viewModel.isScanning)

            if viewModel.isScanning {
                ProgressView("Reading receipt…")
            }

            ForEach(viewModel.scanFindings, id: \.self) { finding in
                Label(finding, systemImage: "sparkles")
                    .font(.callout)
            }

            if viewModel.receiptImageData != nil, !viewModel.isScanning {
                Toggle("Also add a 1-year warranty with this receipt", isOn: $viewModel.addWarrantyFromReceipt)
            }
        } header: {
            Text("Quick add from receipt")
        } footer: {
            Text("On-device AI reads the receipt and fills in the device. Check the fields before saving.")
        }
    }

    private var photoSection: some View {
        Section("Photo") {
            HStack(spacing: 16) {
                DeviceIconView(photoData: viewModel.photoData, category: viewModel.category, size: 72)

                VStack(alignment: .leading, spacing: 8) {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label(viewModel.photoData == nil ? "Add Photo" : "Change Photo", systemImage: "camera")
                    }
                    if viewModel.photoData != nil {
                        Button("Remove Photo", role: .destructive) {
                            viewModel.photoData = nil
                        }
                    } else {
                        Text("Without a photo, the category icon is shown.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.borderless)   // two buttons in one row must each get their own taps
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Loading pictures

    private func loadPhoto(_ item: PhotosPickerItem) async {
        if let data = try? await item.loadTransferable(type: Data.self),
           let thumbnail = ImageResizer.deviceThumbnail(from: data) {
            viewModel.photoData = thumbnail
        } else {
            errorMessage = "The selected photo could not be loaded."
        }
        photoItem = nil
    }

    private func scanReceipt(_ item: PhotosPickerItem) async {
        if let data = try? await item.loadTransferable(type: Data.self) {
            await viewModel.scanReceipt(data)
            if let message = viewModel.scanErrorMessage {
                errorMessage = message
                viewModel.scanErrorMessage = nil
            }
        } else {
            errorMessage = "The receipt photo could not be loaded."
        }
        receiptItem = nil
    }
}

#Preview {
    DeviceFormView()
        .modelContainer(PreviewData().container)
}
