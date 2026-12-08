//
//  CartLineRow.swift
//  JustScan
//
//  One cart line: name and line total, then `qty × unitPrice` with a stepper
//  (04 §10). The quantity changes in place; tapping the figure opens a number
//  pad for the customer who wants forty. Zero removes the line (R-04-16).
//

import SwiftUI

struct CartLineRow: View {
    static let maxQty = 9_999

    let line: DraftLine
    let stockWarning: String?
    let onQty: (Int) -> Void
    let onEditQty: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            heading {
                Text(line.name)
                if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 12) }
                Text(Rp.format(line.lineTotalRp))
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            .accessibilityElement(children: .combine)

            Stepper(value: Binding(get: { line.qty }, set: onQty), in: 0...Self.maxQty) {
                Button(action: onEditQty) {
                    Text("\(line.qty) × \(Rp.format(line.unitPriceRp))")
                        .font(.subheadline)
                        .monospacedDigit()
                }
                .buttonStyle(.borderless)
                .accessibilityHint("Ketik jumlah")
            }

            if let stockWarning {
                // A warning, never a block. The sale always proceeds
                // (R-04-6, D-05).
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .accessibilityHidden(true)
                    Text(stockWarning)
                }
                .font(.footnote)
                .foregroundStyle(.red)
            }
        }
        .padding(.vertical, 2)
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
    }

    private func heading(@ViewBuilder content: () -> some View) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 0))
        return layout(content)
    }
}

#if DEBUG
#Preview {
    List {
        CartLineRow(
            line: DraftLine(productID: UUID(), name: "Chitato Sapi Panggang 68g",
                            unitPriceRp: 12_000, qty: 2),
            stockWarning: nil, onQty: { _ in }, onEditQty: {}
        )
        CartLineRow(
            line: DraftLine(productID: UUID(), name: "Teh Botol Sosro 350ml",
                            unitPriceRp: 5_000, qty: 3),
            stockWarning: "Stok tinggal 2", onQty: { _ in }, onEditQty: {}
        )
    }
}
#endif
