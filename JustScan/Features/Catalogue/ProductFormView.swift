//
//  ProductFormView.swift
//  JustScan
//
//  New and edit, one sheet (03 §10). Barcode shown and locked, name, price
//  formatted live, opening stock for a new product, and the supplier through
//  module 02's shared `ContactField`.
//
//  It opens on the name field with the keyboard up: filling a catalogue is this
//  form two hundred times over, and every tap here is two hundred taps.
//
//  The R-03-8 warning is a yellow inline banner above the fields — never a
//  blocking alert. The operator is allowed to be right about their own shop.
//

import SwiftUI

struct ProductFormView: View {
    @State private var model: ProductFormViewModel
    private let offersScanAgain: Bool
    /// The flag is true when the operator chose "Simpan & Scan Lagi".
    private let onSaved: (Product, Bool) -> Void
    private let onShowExisting: (Product) -> Void

    private enum Field { case name, price }

    @FocusState private var focus: Field?
    @State private var isConfirmingClose = false
    @Environment(\.dismiss) private var dismiss

    init(mode: ProductFormViewModel.Mode,
         container: AppContainer,
         offersScanAgain: Bool = false,
         onSaved: @escaping (Product, Bool) -> Void,
         onShowExisting: @escaping (Product) -> Void) {
        self.offersScanAgain = offersScanAgain
        self.onSaved = onSaved
        self.onShowExisting = onShowExisting
        _model = State(
            initialValue: ProductFormViewModel(mode: mode,
                                               catalogue: container.catalogue,
                                               contacts: container.contacts)
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                if let warning = model.internalCodeWarning {
                    Section {
                        InternalCodeBanner(message: warning)
                    }
                    .listRowBackground(Color.yellow.opacity(0.15))
                }

                Section {
                    TextField("Nama produk", text: $model.name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .focused($focus, equals: .name)
                        .submitLabel(.next)
                        .onSubmit { focus = .price }

                    LabeledContent("Harga") {
                        RupiahField(prompt: "Rp 0", amountRp: price)
                            .multilineTextAlignment(.trailing)
                            .focused($focus, equals: .price)
                    }

                    if model.isNew {
                        LabeledContent("Stok awal") {
                            TextField("0", value: $model.openingQty, format: .number)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .monospacedDigit()
                        }
                    }
                }

                Section {
                    LabeledContent("Barcode", value: model.barcodeLabel)
                        .monospacedDigit()
                    ContactField(label: "Supplier", viewModel: model.supplierField)
                }

            }
            .scrollDismissesKeyboard(.interactively)
            .bottomActionBar {
                if offersScanAgain {
                    Button { save(scanAgain: true) } label: {
                        Label("Simpan & Scan Lagi", systemImage: "barcode.viewfinder")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .primaryActionStyle()
                    .disabled(!model.canSave)
                }
            }
            .navigationTitle(model.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .alert(
                "Tidak bisa menyimpan",
                isPresented: Binding(get: { model.errorMessage != nil },
                                     set: { if !$0 { model.dismissError() } })
            ) {
                // §11: the operator can go straight to the product holding the
                // code.
                if let existing = model.conflicting {
                    Button("Lihat") {
                        model.dismissError()
                        onShowExisting(existing)
                        dismiss()
                    }
                }
                Button("Tutup", role: .cancel) { model.dismissError() }
            } message: {
                Text(model.errorMessage ?? "")
            }
        }
        .interactiveDismissDisabled(model.hasChanges)
        .onAppear { if model.isNew { focus = .name } }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Batal", role: .cancel) {
                if model.hasChanges { isConfirmingClose = true } else { dismiss() }
            }
            .confirmationDialog("Buang perubahan?", isPresented: $isConfirmingClose,
                                titleVisibility: .visible) {
                Button("Buang", role: .destructive) { dismiss() }
                Button("Lanjut Mengisi", role: .cancel) { }
            }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Simpan") { save(scanAgain: false) }
                .disabled(!model.canSave)
        }
    }

    private func save(scanAgain: Bool) {
        guard let saved = model.save() else { return }
        onSaved(saved, scanAgain)
        dismiss()
    }

    /// The form treats an unset price as 0 (R-03-5); the field shows its prompt.
    private var price: Binding<Int?> {
        Binding(get: { model.priceRp == 0 ? nil : model.priceRp },
                set: { model.priceRp = $0 ?? 0 })
    }
}

/// R-03-8. Yellow, inline, above the fields — the operator may proceed
/// regardless.
private struct InternalCodeBanner: View {
    let message: String

    var body: some View {
        Label {
            Text(message)
                .font(.footnote)
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
        }
    }
}
