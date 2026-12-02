import PhotosUI
import SwiftData
import SwiftUI
import UIKit

struct WarrantyFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var viewModel: WarrantyFormViewModel
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isShowingReceipt = false
    @State private var errorMessage: String?

    init(device: Device, warranty: Warranty? = nil) {
        _viewModel = State(
            initialValue: WarrantyFormViewModel(device: device, warranty: warranty)
        )
    }

    private var canSave: Bool {
        selectedPhoto == nil && !viewModel.isScanning && viewModel.canSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Provider", text: $viewModel.provider)
                    DatePicker(
                        "Start date",
                        selection: $viewModel.startDate,
                        displayedComponents: .date
                    )
                    DatePicker(
                        "End date",
                        selection: $viewModel.endDate,
                        in: viewModel.startDate...,
                        displayedComponents: .date
                    )
                } header: {
                    Text("Warranty")
                } footer: {
                    if let validationMessage = viewModel.validationMessage {
                        Text(validationMessage)
                            .foregroundStyle(.red)
                    }
                }

                Section("Purchase details") {
                    TextField("Store", text: $viewModel.storeName)
                    TextField("Receipt number", text: $viewModel.receiptNumber)
                    TextField(
                        "Coverage notes",
                        text: $viewModel.coverageNotes,
                        axis: .vertical
                    )
                    .lineLimit(3...6)
                }

                receiptSection
                scanResultsSection
            }
            .navigationTitle(viewModel.isEditing ? "Edit Warranty" : "New Warranty")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard canSave else { return }
                        do {
                            try viewModel.save(in: context)
                            dismiss()
                        } catch {
                            errorMessage = "The warranty could not be saved. \(error.localizedDescription)"
                        }
                    }
                    .disabled(!canSave)
                }
            }
            .task(id: selectedPhoto) { [selectedPhoto] in
                guard let selectedPhoto else { return }
                await loadReceipt(selectedPhoto)
            }
            .alert(
                "Warranty",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .fullScreenCover(isPresented: $isShowingReceipt) {
                if let data = viewModel.receiptImageData,
                   let image = UIImage(data: data) {
                    WarrantyReceiptView(image: image)
                }
            }
        }
    }

    private func loadReceipt(_ photo: PhotosPickerItem) async {
        do {
            let data = try await photo.loadTransferable(type: Data.self)
            guard !Task.isCancelled, selectedPhoto == photo else { return }

            if let data, UIImage(data: data) != nil {
                viewModel.receiptImageData = data
            } else {
                errorMessage = "The selected photo could not be loaded."
            }
        } catch {
            guard !Task.isCancelled, selectedPhoto == photo else { return }
            errorMessage = "The selected photo could not be loaded. \(error.localizedDescription)"
        }
        selectedPhoto = nil
    }

    @ViewBuilder
    private var receiptSection: some View {
        Section("Receipt") {
            if selectedPhoto != nil {
                ProgressView("Loading receipt photo…")
            }

            if let data = viewModel.receiptImageData,
               let image = UIImage(data: data) {
                Button {
                    isShowingReceipt = true
                } label: {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .accessibilityLabel("View receipt full screen")
                }
                .buttonStyle(.plain)

                if viewModel.isScanning {
                    ProgressView("Reading receipt…")
                } else {
                    Button {
                        Task { await scanReceipt() }
                    } label: {
                        Label("Scan Receipt (on-device AI)", systemImage: "text.viewfinder")
                    }
                }

                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    Label("Replace Photo", systemImage: "photo.badge.plus")
                }

                Button("Remove Photo", role: .destructive) {
                    selectedPhoto = nil
                    viewModel.receiptImageData = nil
                }
            } else {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    Label("Attach Receipt Photo", systemImage: "photo.badge.plus")
                }
            }
        }
    }

    /// What the scanner filled in, so the user can check it before saving.
    @ViewBuilder
    private var scanResultsSection: some View {
        if !viewModel.scanFindings.isEmpty {
            Section {
                ForEach(viewModel.scanFindings, id: \.self) { finding in
                    Label(finding, systemImage: "sparkles")
                }
            } header: {
                Text("Found on receipt")
            } footer: {
                Text("Read on this device with Apple's Vision text recognition. Check the fields above before saving.")
            }
        }
    }

    private func scanReceipt() async {
        await viewModel.scanReceipt()
        if let message = viewModel.scanErrorMessage {
            errorMessage = message
            viewModel.scanErrorMessage = nil
        }
    }
}

private struct WarrantyReceiptView: View {
    @Environment(\.dismiss) private var dismiss
    let image: UIImage

    var body: some View {
        NavigationStack {
            ScrollView {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
            }
            .background(Color.black)
            .navigationTitle("Receipt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
