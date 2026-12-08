//
//  ProductDetailView.swift
//  JustScan
//
//  Name, price, supplier, current stock in large type, and the ledger that
//  explains it — newest first (03 §10).
//
//  Every action here routes through a service. This view never assigns
//  `stockQty` and never touches a `ModelContext`.
//

import SwiftUI

struct ProductDetailView: View {
    private let container: AppContainer
    @State private var model: ProductDetailViewModel
    @Binding private var path: [ProductListViewModel.Route]

    @State private var isAddingStock = false
    @State private var isAdjusting = false
    @State private var isEditing = false
    @ScaledMetric(relativeTo: .largeTitle) private var stockSize: CGFloat = 64
    @State private var isConfirmingDelete = false

    init(product: Product,
         container: AppContainer,
         path: Binding<[ProductListViewModel.Route]>) {
        _path = path
        self.container = container
        _model = State(
            initialValue: ProductDetailViewModel(product: product,
                                                 catalogue: container.catalogue,
                                                 stock: container.stock)
        )
    }

    var body: some View {
        List {
            stockSection
            detailSection
            ledgerSection
        }
        .navigationTitle("Detail Produk")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("Ubah") { isEditing = true }
                menu
            }
        }
        .onAppear { model.load() }
        .onChange(of: model.isDeleted) { if model.isDeleted { path.removeLast() } }
        .sheet(isPresented: $isEditing) {
            ProductFormView(mode: .edit(model.product), container: container,
                            onSaved: { _, _ in }, onShowExisting: { _ in })
        }
        .sheet(isPresented: $isAddingStock) {
            AddStockSheet(productName: model.product.name,
                          currentQty: model.product.stockQty) { model.addStock($0) }
        }
        .sheet(isPresented: $isAdjusting) {
            AdjustStockSheet(productName: model.product.name,
                             currentQty: model.product.stockQty) { counted, note in
                model.adjust(countedQty: counted, note: note)
            }
        }
        .confirmationDialog("Hapus produk ini?",
                            isPresented: $isConfirmingDelete,
                            titleVisibility: .visible) {
            Button("Hapus", role: .destructive) { model.delete() }
            Button("Batal", role: .cancel) {}
        } message: {
            Text("Produk hilang dari katalog dan dari hasil scan. Riwayat penjualan tidak berubah.")
        }
        .alert("Hitung Ulang", isPresented: Binding(
            get: { model.recomputeResult != nil },
            set: { if !$0 { model.dismissRecomputeResult() } })
        ) {
            Button("Tutup", role: .cancel) { model.dismissRecomputeResult() }
        } message: {
            Text(recomputeMessage)
        }
        .errorAlert("Terjadi kesalahan", message: model.errorMessage,
                    onDismiss: model.dismissError)
    }

    /// The quantity, and directly under it the two things that change it.
    private var stockSection: some View {
        Section {
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text(model.product.name)
                        .font(.title3.weight(.semibold))
                        .multilineTextAlignment(.center)
                    Text("\(model.product.stockQty)")
                        .font(.system(size: stockSize, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(model.product.stockQty <= 0 ? Color.red : Color.primary)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .contentTransition(.numericText())
                        .animation(.snappy, value: model.product.stockQty)
                    Text("Stok saat ini")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) { stockButtons }
                    VStack(spacing: 10) { stockButtons }
                }
                .controlSize(.large)
                .buttonBorderShape(.capsule)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }

    @ViewBuilder
    private var stockButtons: some View {
        Button { isAddingStock = true } label: {
            Text("Tambah Stok").lineLimit(1).fixedSize().frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)

        Button { isAdjusting = true } label: {
            Text("Koreksi Stok").lineLimit(1).fixedSize().frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
    }

    /// Read-only. Changing any of it is Ubah, where it can be cancelled — a
    /// stray tap here must not detach a supplier.
    private var detailSection: some View {
        Section("Detail") {
            LabeledContent("Harga", value: Rp.format(model.product.priceRp))
            LabeledContent("Barcode", value: model.product.barcode ?? "Tanpa barcode")
            if let supplier = model.product.supplier {
                LabeledContent("Supplier", value: supplier.name)
            }
        }
        .monospacedDigit()
    }

    @ViewBuilder
    private var ledgerSection: some View {
        Section("Riwayat Stok") {
            if model.movements.isEmpty {
                // Zero stock is the absence of movements, never a movement of
                // zero (R-03-13) — so an empty ledger is a normal state, not an
                // error.
                Text("Belum ada pergerakan stok.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(model.movements) { movement in
                    StockMovementRow(movement: movement)
                }
            }
        }
    }

    private var menu: some View {
        Menu {
            Button {
                model.recompute()
            } label: {
                Label("Hitung Ulang dari Riwayat", systemImage: "arrow.triangle.2.circlepath")
            }

            Divider()

            Button(role: .destructive) {
                isConfirmingDelete = true
            } label: {
                Label("Hapus", systemImage: "trash")
            }
        } label: {
            Label("Menu", systemImage: "ellipsis")
        }
    }

    /// A difference is a cache bug, so it is stated plainly rather than
    /// smoothed over (03 §3).
    private var recomputeMessage: String {
        guard let result = model.recomputeResult else { return "" }
        return result.matches
            ? "Stok cocok: \(result.after)."
            : "Stok tercatat \(result.before), hasil hitung ulang \(result.after). "
            + "Angka sudah diperbaiki."
    }
}
