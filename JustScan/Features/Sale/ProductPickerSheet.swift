//
//  ProductPickerSheet.swift
//  JustScan
//
//  The manual path to a sale (04 §3, R-03-3): for goods with no barcode, a code
//  the camera cannot read, or a phone whose camera is refused. Each tap adds
//  one, and the sheet stays up so several items take one visit.
//

import SwiftUI

struct ProductPickerSheet: View {
    private let cart: CartViewModel
    private let container: AppContainer
    @State private var model: ProductPickerViewModel
    @State private var isCreating = false
    @Environment(\.dismiss) private var dismiss

    init(cart: CartViewModel, container: AppContainer) {
        self.cart = cart
        self.container = container
        _model = State(initialValue: ProductPickerViewModel(catalogue: container.catalogue))
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Cari Produk")
                .navigationBarTitleDisplayMode(.inline)
                .searchable(text: $model.query,
                            placement: .navigationBarDrawer(displayMode: .always),
                            prompt: "Nama produk")
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Produk baru", systemImage: "plus") { isCreating = true }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Selesai") { dismiss() }
                    }
                }
                .onAppear { model.load() }
                .onChange(of: model.query) { model.load() }
                .sheet(isPresented: $isCreating, onDismiss: model.load) {
                    ProductFormView(
                        mode: .create(barcode: nil),
                        container: container,
                        onSaved: { product, _ in cart.addCreated(product) },
                        onShowExisting: { cart.addCreated($0) }
                    )
                }
                .errorAlert("Terjadi kesalahan", message: model.errorMessage,
                            onDismiss: model.dismissError)
                .sensoryFeedback(.success, trigger: cart.addCount)
        }
    }

    @ViewBuilder
    private var content: some View {
        if !model.products.isEmpty {
            List(model.products) { product in
                Button {
                    cart.add(product)
                } label: {
                    row(product)
                }
                .accessibilityHint("Tambah ke keranjang")
            }
            .listStyle(.plain)
        } else if model.query.isEmpty {
            ContentUnavailableView {
                Label("Belum ada produk", systemImage: "shippingbox")
            } description: {
                Text("Tambahkan produk pertama kamu.")
            } actions: {
                Button("Tambah Produk") { isCreating = true }
                    .buttonStyle(.borderedProminent)
            }
        } else {
            ContentUnavailableView.search(text: model.query)
        }
    }

    private func row(_ product: Product) -> some View {
        let qty = cart.qty(of: product.id)
        return HStack {
            ProductRow(product: product)
            if qty > 0 {
                Text("\(qty)")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .frame(minWidth: 28, minHeight: 28)
                    .background(.tint, in: .capsule)
                    .accessibilityLabel("\(qty) di keranjang")
            } else {
                Image(systemName: "plus.circle")
                    .font(.title2)
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(.rect)
    }
}
