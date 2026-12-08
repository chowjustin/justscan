//
//  ProductListView.swift
//  JustScan
//
//  The Produk tab (03 §10). Name-ascending, deleted rows absent, search always
//  in view. Scan adds a product by its barcode; + adds one that has none.
//
//  Creating is a sheet, not a push: it is a self-contained task with its own
//  Batal and Simpan.
//
//  No SwiftData, no @Query, no money arithmetic.
//

import SwiftUI

struct ProductListView: View {
    private let container: AppContainer
    @State private var model: ProductListViewModel
    @State private var path: [ProductListViewModel.Route] = []
    @State private var isScanning = false
    @State private var newProduct: NewProduct?
    /// What to do once the form sheet is fully gone. Presenting the scanner, or
    /// pushing, while the sheet is still leaving is dropped by the system.
    @State private var afterForm: AfterForm?

    private struct NewProduct: Identifiable {
        let id = UUID()
        let barcode: String?
    }

    private enum AfterForm {
        case scanAgain
        case show(Product)
    }

    init(container: AppContainer) {
        self.container = container
        _model = State(
            initialValue: ProductListViewModel(catalogue: container.catalogue,
                                               scanner: container.scanner)
        )
    }

    var body: some View {
        NavigationStack(path: $path) {
            content
                .navigationTitle("Produk")
                .navigationBarTitleDisplayMode(.inline)
                .searchable(text: $model.query,
                            placement: .navigationBarDrawer(displayMode: .always),
                            prompt: "Cari produk")
                .toolbar { toolbar }
                .navigationDestination(for: ProductListViewModel.Route.self, destination: destination)
                .sheet(item: $newProduct, onDismiss: formDismissed, content: form)
                .onChange(of: model.query) { model.load() }
                .onChange(of: model.filter) { model.load() }
                .onAppear { model.load() }
                .errorAlert("Tidak bisa memindai", message: model.errorMessage,
                            onDismiss: model.dismissError)
        }
    }

    @ViewBuilder
    private var content: some View {
        if model.isEmpty {
            ContentUnavailableView {
                Label("Belum ada produk", systemImage: "shippingbox")
            } description: {
                Text("Scan barcode untuk mulai.")
            } actions: {
                Button(action: scan) {
                    Label("Scan Barcode", systemImage: "barcode.viewfinder")
                }
                .buttonStyle(.borderedProminent)
                .disabled(isScanning)

                Button("Tambah Tanpa Barcode") { newProduct = NewProduct(barcode: nil) }
            }
        } else if !model.products.isEmpty {
            List(model.products) { product in
                NavigationLink(value: ProductListViewModel.Route.detail(product)) {
                    ProductRow(product: product)
                }
            }
            .listStyle(.plain)
        } else if !model.query.isEmpty {
            ContentUnavailableView.search(text: model.query)
        } else {
            ContentUnavailableView("Tidak ada stok yang habis", systemImage: "checkmark.circle")
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu {
                Picker("Tampilkan", selection: $model.filter) {
                    ForEach(ProductListViewModel.StockFilter.allCases, id: \.self) { filter in
                        Text(filter.label).tag(filter)
                    }
                }
            } label: {
                Label("Saring", systemImage: model.filter == .all
                      ? "line.3.horizontal.decrease"
                      : "line.3.horizontal.decrease.circle.fill")
            }
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button("Tambah tanpa barcode", systemImage: "plus") {
                newProduct = NewProduct(barcode: nil)
            }
            Button("Scan barcode", systemImage: "barcode.viewfinder", action: scan)
                .disabled(isScanning)
        }
    }

    private func form(_ new: NewProduct) -> some View {
        ProductFormView(
            mode: .create(barcode: new.barcode),
            container: container,
            offersScanAgain: new.barcode != nil,
            onSaved: { product, scanAgain in
                afterForm = scanAgain ? .scanAgain : .show(product)
            },
            onShowExisting: { afterForm = .show($0) }
        )
    }

    private func formDismissed() {
        model.load()
        switch afterForm {
        case .scanAgain:         scan()
        case .show(let product): path = [.detail(product)]
        case nil:                break
        }
        afterForm = nil
    }

    private func scan() {
        guard !isScanning else { return }
        isScanning = true
        Task {
            defer { isScanning = false }
            // A cancelled scan returns nil and changes nothing (03 §3.2).
            switch await model.scan() {
            case .newProduct(let barcode): newProduct = NewProduct(barcode: barcode)
            case .detail(let product):     path = [.detail(product)]
            case nil:                      break
            }
        }
    }

    @ViewBuilder
    private func destination(for route: ProductListViewModel.Route) -> some View {
        if case .detail(let product) = route {
            ProductDetailView(product: product, container: container, path: $path)
        }
    }
}
