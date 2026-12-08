//
//  PaymentSuccessView.swift
//  JustScan
//
//  Change due, in the largest type the screen allows, or "Lunas" (04 §10).
//
//  When there is change to hand back it stays until the operator says they are
//  done: they are counting notes, and the figure must not leave mid-count. With
//  nothing to hand back it clears itself after three seconds (04 §3.6).
//
//  The cart is already empty by the time this appears — the reset happens at
//  commit, not at dismissal (AC-04-18).
//

import SwiftUI

struct PaymentSuccessView: View {
    let sale: Sale
    let dismissesItself: Bool
    let onDismiss: () -> Void

    /// 04 §3.6.
    private static let autoDismissAfter = Duration.seconds(3)

    @State private var hasAppeared = false
    @ScaledMetric(relativeTo: .largeTitle) private var amountSize: CGFloat = 64

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(.green)
                    .symbolEffect(.bounce, value: hasAppeared)
                    .accessibilityHidden(true)

                headline
                    .accessibilityElement(children: .combine)

                receipt
            }
            .padding(24)
            .padding(.top, 40)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .bottomActionBar {
            Button(action: onDismiss) {
                Text("Transaksi Baru")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .primaryActionStyle()
        }
        .onAppear { hasAppeared = true }
        .task {
            guard dismissesItself else { return }
            try? await Task.sleep(for: Self.autoDismissAfter)
            guard !Task.isCancelled else { return }
            onDismiss()
        }
    }

    @ViewBuilder
    private var headline: some View {
        if let changeRp = sale.changeRp, changeRp > 0 {
            VStack(spacing: 4) {
                Text("Kembalian")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                bigText(Rp.format(changeRp))
            }
        } else {
            // R-04-10: a QRIS sale's change is nil, "not applicable" — there is
            // no amount to show.
            VStack(spacing: 4) {
                bigText("Lunas")
                Text(sale.changeRp == nil ? "QRIS" : "Uang pas")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func bigText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: amountSize, weight: .bold, design: .rounded))
            .minimumScaleFactor(0.3)
            .lineLimit(1)
            .monospacedDigit()
    }

    private var receipt: some View {
        VStack(spacing: 10) {
            LabeledContent("Total", value: Rp.format(sale.totalRp))
            if let receivedRp = sale.cashReceivedRp {
                LabeledContent("Uang diterima", value: Rp.format(receivedRp))
            }
            LabeledContent("Nomor", value: sale.number)
        }
        .monospacedDigit()
        .padding()
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 24))
    }
}

#if DEBUG
#Preview("Tunai") {
    PaymentSuccessView(
        sale: Sale(number: "20260821-001", totalRp: 29_000, method: .cash,
                   cashReceivedRp: 50_000, changeRp: 21_000),
        dismissesItself: false, onDismiss: {}
    )
}

#Preview("QRIS") {
    PaymentSuccessView(
        sale: Sale(number: "20260821-002", totalRp: 29_000, method: .qris),
        dismissesItself: false, onDismiss: {}
    )
}
#endif
