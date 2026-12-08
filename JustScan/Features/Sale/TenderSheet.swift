//
//  TenderSheet.swift
//  JustScan
//
//  Total, `Tunai | QRIS`, the notes a customer is likely to hand over as large
//  tiles, and one confirm button in thumb reach that names the amount it will
//  record (04 §10).
//
//  Every number on this sheet comes from `TenderViewModel`; the view does no
//  arithmetic and formats money only through `Rp.format`.
//

import SwiftUI

struct TenderSheet: View {
    let totalRp: Int
    /// Committed by the caller — a sheet does not call a service.
    let onConfirm: (PaymentMethod, Int?) -> Void

    @State private var model: TenderViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isCashFocused: Bool
    @ScaledMetric(relativeTo: .headline) private var tileMinWidth: CGFloat = 130

    init(totalRp: Int, onConfirm: @escaping (PaymentMethod, Int?) -> Void) {
        self.totalRp = totalRp
        self.onConfirm = onConfirm
        _model = State(initialValue: TenderViewModel(totalRp: totalRp))
    }

    var body: some View {
        NavigationStack {
            Form {
                totalSection
                if model.method == .cash {
                    tilesSection
                    cashSection
                } else {
                    qrisSection
                }
            }
            .contentMargins(.top, 0, for: .scrollContent)
            .scrollDismissesKeyboard(.interactively)
            .bottomActionBar {
                VStack(spacing: 10) {
                    if isCashFocused { balance.padding(.horizontal, 8) }
                    confirmButton
                }
            }
            .navigationTitle("Bayar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Never a modal the operator can be trapped in
                // (CONVENTIONS.md).
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal", role: .cancel) { dismiss() }
                }
            }
            .sensoryFeedback(.selection, trigger: model.cashText)
        }
    }

    private var totalSection: some View {
        Section {
            VStack(spacing: 16) {
                VStack(spacing: 2) {
                    Text("Total")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(Rp.format(totalRp))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .monospacedDigit()
                }
                .accessibilityElement(children: .combine)

                Picker("Metode", selection: $model.method.animation(.snappy)) {
                    Text("Tunai").tag(PaymentMethod.cash)
                    Text("QRIS").tag(PaymentMethod.qris)
                }
                .pickerStyle(.segmented)
                .controlSize(.large)
            }
            .frame(maxWidth: .infinity)
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets())
    }

    private var tilesSection: some View {
        Section {
            // Adaptive, so the tiles drop to one column at large type rather
            // than breaking an amount across lines.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: tileMinWidth), spacing: 10)],
                      spacing: 10) {
                tile("Uang Pas", amountRp: totalRp) { model.selectExactAmount() }
                ForEach(model.quickPicks, id: \.self) { amount in
                    tile(Rp.format(amount), amountRp: amount) {
                        model.select(amountRp: amount)
                    }
                }
            }
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets())
    }

    private func tile(_ title: String, amountRp: Int,
                      action: @escaping () -> Void) -> some View {
        let isSelected = model.cashReceivedRp == amountRp
        return Button {
            isCashFocused = false
            action()
        } label: {
            Text(title)
                .font(.headline)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 52)
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .background(isSelected ? AnyShapeStyle(.tint)
                                       : AnyShapeStyle(Color(.secondarySystemGroupedBackground)),
                            in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var cashSection: some View {
        Section {
            LabeledContent("Uang diterima") {
                RupiahField(prompt: "Rp 0", amountRp: $model.enteredRp)
                    .multilineTextAlignment(.trailing)
                    .font(.title3.weight(.semibold))
                    .focused($isCashFocused)
            }

            if !isCashFocused { balance }
        }
    }

    /// What is owed, either way. While typing it moves up beside the confirm
    /// button, because the keyboard covers the row it normally sits in.
    @ViewBuilder
    private var balance: some View {
        if let shortfallRp = model.visibleShortfallRp {
            // 04 §11: "Kurang Rp 4.000".
            LabeledContent("Kurang", value: Rp.format(shortfallRp))
                .foregroundStyle(.red)
        } else if let changeRp = model.changeRp {
            LabeledContent("Kembalian") {
                Text(Rp.format(changeRp))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.primary)
                    .monospacedDigit()
            }
        }
    }

    private var qrisSection: some View {
        // No amount entry: QRIS is exact by construction, and confirming means
        // "I saw the payment succeed on the customer's phone" (04 §3, D-08).
        Section {
            Label("Minta pelanggan scan QRIS di meja kasir.", systemImage: "qrcode")
            Label("Pastikan pembayaran sudah berhasil sebelum konfirmasi.",
                  systemImage: "checkmark.circle")
        }
    }

    private var confirmButton: some View {
        Button {
            onConfirm(model.method, model.cashReceivedRp)
        } label: {
            Text(model.confirmTitle)
                .font(.headline)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
        }
        .primaryActionStyle()
        .disabled(!model.canConfirm)
    }
}

#if DEBUG
#Preview {
    TenderSheet(totalRp: 29_000) { _, _ in }
}
#endif
