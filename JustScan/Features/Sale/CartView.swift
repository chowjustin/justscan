//
//  CartView.swift
//  JustScan
//
//  The Jual tab — the app's home screen, and the one that never navigates away
//  from itself during a normal sale (04 §1, §10).
//
//  Top to bottom: the live camera while it is open, the cart with the newest
//  line first, and the total with every action in the bottom third, reachable
//  one-handed at a counter.
//
//  No SwiftData, no @Query, no arithmetic. Money renders through `Rp.format`.
//

import SwiftUI

struct CartView: View {
    private let container: AppContainer
    @State private var model: CartViewModel
    @State private var isPaying = false
    @State private var isPicking = false
    @State private var isConfirmingDiscard = false
    @State private var newBarcode: UnknownBarcode?
    @State private var editingLine: DraftLine?
    @State private var qtyText = ""

    @Environment(\.scenePhase) private var scenePhase

    init(container: AppContainer) {
        self.container = container
        _model = State(
            initialValue: CartViewModel(catalogue: container.catalogue,
                                        sales: container.sales,
                                        scanner: container.scanner,
                                        contacts: container.contacts)
        )
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if model.isScannerOpen { scannerPanel }
                if let code = model.unknownBarcode {
                    UnknownBarcodeBanner(
                        barcode: code,
                        onAdd: { newBarcode = UnknownBarcode(code: code) },
                        onDismiss: model.dismissUnknownBarcode
                    )
                }
                cart
            }
            .animation(.snappy, value: model.isScannerOpen)
            .animation(.snappy, value: model.unknownBarcode)
            .background(Color(.systemGroupedBackground))
            // The quantity alert's keyboard must not shove the cart around.
            .ignoresSafeArea(.keyboard, edges: .bottom)
            .bottomActionBar { actionBar }
            .navigationTitle("Jual")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .sheet(isPresented: $isPaying, onDismiss: model.dismissSuccess) {
                PaymentSheet(model: model)
            }
            .sheet(isPresented: $isPicking) {
                ProductPickerSheet(cart: model, container: container)
            }
            .sheet(item: $newBarcode) { unknown in
                ProductFormView(
                    mode: .create(barcode: unknown.code),
                    container: container,
                    onSaved: { product, _ in model.addCreated(product) },
                    onShowExisting: { model.addCreated($0) }
                )
            }
            .alert("Ubah Jumlah",
                   isPresented: Binding(get: { editingLine != nil },
                                        set: { if !$0 { editingLine = nil } }),
                   presenting: editingLine) { line in
                TextField("\(line.qty)", text: $qtyText)
                    .keyboardType(.numberPad)
                Button("Batal", role: .cancel) { }
                Button("Simpan") {
                    if let qty = Int(qtyText) {
                        model.setQty(min(qty, CartLineRow.maxQty), for: line.productID)
                    }
                }
            } message: { line in
                Text(line.name)
            }
            // The payment sheet shows its own errors; two alerts on one state
            // would fight over who presents.
            .errorAlert("Tidak bisa melanjutkan",
                        message: isPaying ? nil : model.errorMessage,
                        onDismiss: model.dismissError)
            // 04 §10: success on line add and on tender complete, warning on an
            // unknown barcode.
            .sensoryFeedback(.success, trigger: model.addCount)
            .sensoryFeedback(.success, trigger: model.saleCount)
            .sensoryFeedback(.warning, trigger: model.unknownCount)
            .onChange(of: model.addCount) { announceLastAdded() }
        }
    }

    // MARK: - Camera

    private var scannerPanel: some View {
        LiveScannerView(
            isPaused: isPaying || isPicking || newBarcode != nil || scenePhase != .active,
            onCode: { model.handle(code: $0) },
            onUnavailable: model.scannerBecameUnavailable
        )
        .frame(height: 220)
        .overlay(alignment: .bottom) {
            ScannerCaption(line: model.lastAdded)
                .padding(10)
        }
        .clipShape(.rect(cornerRadius: 24))
        .padding(.horizontal)
        .padding(.top, 8)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    // MARK: - Cart

    @ViewBuilder
    private var cart: some View {
        if model.isEmpty {
            ContentUnavailableView {
                Label("Keranjang kosong", systemImage: "cart")
            } description: {
                Text("Scan barang, atau cari namanya kalau tidak ada barcode.")
            }
            .frame(maxHeight: .infinity)
        } else {
            List {
                Section {
                    ForEach(model.lines, id: \.productID) { line in
                        CartLineRow(
                            line: line,
                            stockWarning: model.stockWarning(for: line),
                            onQty: { model.setQty($0, for: line.productID) },
                            onEditQty: {
                                qtyText = ""
                                editingLine = line
                            }
                        )
                        .swipeActions(edge: .trailing) {
                            Button("Hapus", systemImage: "trash", role: .destructive) {
                                model.remove(productID: line.productID)
                            }
                        }
                    }
                }

                Section {
                    // Module 02's shared row, embedded as "Pelanggan"
                    // (04 §3.9). Optional, always.
                    ContactField(label: "Pelanggan", viewModel: model.customerField)
                }
            }
            .listStyle(.insetGrouped)
            .contentMargins(.top, 12, for: .scrollContent)
            .animation(.snappy, value: model.lines.map(\.productID))
        }
    }

    // MARK: - Bottom bar

    private var actionBar: some View {
        VStack(spacing: 12) {
            if !model.isEmpty {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(model.itemCount) barang")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(Rp.format(model.totalRp))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .minimumScaleFactor(0.4)
                        .lineLimit(1)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(.snappy, value: model.totalRp)
                        .accessibilityLabel("Total \(Rp.format(model.totalRp))")
                }
            }

            // Side by side normally; stacked when large type would truncate.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    searchButton.labelStyle(.iconOnly)
                    scanButton
                    payButton
                }
                VStack(spacing: 8) {
                    HStack(spacing: 10) {
                        searchButton.labelStyle(.iconOnly)
                        scanButton
                    }
                    payButton
                }
            }
        }
    }

    private var searchButton: some View {
        Button {
            isPicking = true
        } label: {
            Label("Cari produk", systemImage: "magnifyingglass")
                .font(.headline)
        }
        .secondaryActionStyle()
    }

    private var scanButton: some View {
        Button {
            if model.isScannerOpen {
                model.closeScanner()
            } else {
                Task { await model.openScanner() }
            }
        } label: {
            Label(model.isScannerOpen ? "Tutup" : "Scan",
                  systemImage: model.isScannerOpen ? "xmark" : "barcode.viewfinder")
                .font(.headline)
                .lineLimit(1)
                .fixedSize()
                .frame(maxWidth: .infinity)
        }
        // Scanning is the next step until there is something to pay for.
        .actionStyle(isPrimary: model.isEmpty && !model.isScannerOpen)
    }

    private var payButton: some View {
        Button {
            // Released here so goods still lying in view cannot scan themselves
            // into the next customer's cart.
            model.closeScanner()
            isPaying = true
        } label: {
            Text("Bayar")
                .font(.headline)
                .lineLimit(1)
                .fixedSize()
                .frame(maxWidth: .infinity)
        }
        .actionStyle(isPrimary: model.canTender)
        // R-04-7's guard lives in the service; this is the courtesy.
        .disabled(!model.canTender)
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        // Only offered when there is something to discard (04 §3.8).
        if !model.isEmpty {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Buang keranjang", systemImage: "trash") {
                    isConfirmingDiscard = true
                }
                .confirmationDialog("Buang keranjang?", isPresented: $isConfirmingDiscard,
                                    titleVisibility: .visible) {
                    Button("Buang", role: .destructive) { model.discard() }
                    Button("Batal", role: .cancel) { }
                } message: {
                    Text("Semua barang di keranjang akan dihapus.")
                }
            }
        }
    }

    /// The camera panel's caption, for an operator who cannot see it.
    private func announceLastAdded() {
        guard let line = model.lastAdded else { return }
        AccessibilityNotification.Announcement("\(line.name), jumlah \(line.qty)").post()
    }
}

/// Identity for the new-product sheet.
private struct UnknownBarcode: Identifiable {
    let code: String
    var id: String { code }
}

/// What the camera just read, or what it is waiting for.
private struct ScannerCaption: View {
    let line: DraftLine?

    var body: some View {
        Group {
            if let line {
                Label("\(line.name) · \(line.qty)", systemImage: "checkmark.circle.fill")
            } else {
                Label("Arahkan kamera ke barcode", systemImage: "barcode.viewfinder")
            }
        }
        .font(.subheadline.weight(.semibold))
        .lineLimit(1)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: .capsule)
        .accessibilityHidden(true)      // announced instead
    }
}

/// 04 §3.5. An inline banner, never a dialog: the cart is untouched and the
/// operator can keep scanning.
private struct UnknownBarcodeBanner: View {
    let barcode: String
    let onAdd: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "questionmark.circle.fill")
                .foregroundStyle(.orange)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Produk tidak dikenal")
                        .font(.subheadline.weight(.semibold))
                    Text(barcode)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Button("Tambah Produk Baru", action: onAdd)
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.bordered)
            }

            Spacer(minLength: 0)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .padding([.top, .trailing], -12)
            .accessibilityLabel("Tutup pemberitahuan")
        }
        .padding()
        .background(Color.orange.opacity(0.15), in: .rect(cornerRadius: 24))
        .padding(.horizontal)
        .padding(.top, 12)
    }
}
