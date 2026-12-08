//
//  ProductRow.swift
//  JustScan
//
//  One catalogue row: name, price, and labelled stock (03 §10). Shared by the
//  Produk list and the cashier's product picker.
//

import SwiftUI

struct ProductRow: View {
    let product: Product

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(product.name)
                    .foregroundStyle(Color.primary)
                Text(Rp.format(product.priceRp))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Spacer()
            StockBadge(qty: product.stockQty)
        }
        .padding(.vertical, 2)
    }
}

/// Red at or below zero (03 §10), and worded so the colour is never the only
/// signal. Negative is never clamped and never hidden — it means goods left the
/// shelf that the ledger did not know about (R-03-7).
struct StockBadge: View {
    let qty: Int

    var body: some View {
        Text(qty == 0 ? "Habis" : "Stok \(qty)")
            .font(.subheadline)
            .monospacedDigit()
            .foregroundStyle(qty <= 0 ? Color.red : Color.secondary)
    }
}
