//
//  PaymentSheet.swift
//  JustScan
//
//  Tender, then the result, in one sheet. The success screen replaces the form
//  in place rather than stacking a second presentation on a dismissing one, and
//  a failed tender stays here — with the entered amount intact — instead of
//  dropping the operator back on the cart.
//

import SwiftUI

struct PaymentSheet: View {
    let model: CartViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if let sale = model.completedSale {
                PaymentSuccessView(sale: sale,
                                   dismissesItself: model.successDismissesItself,
                                   onDismiss: { dismiss() })
                    .transition(.opacity)
            } else {
                TenderSheet(totalRp: model.totalRp) { method, cashReceivedRp in
                    withAnimation(.snappy) {
                        _ = model.tender(method: method, cashReceivedRp: cashReceivedRp)
                    }
                }
            }
        }
        .errorAlert("Pembayaran belum tersimpan", message: model.errorMessage,
                    onDismiss: model.dismissError)
    }
}
