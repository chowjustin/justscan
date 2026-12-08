//
//  AdjustStockSheet.swift
//  JustScan
//
//  "Koreksi Stok" — the operator enters the **actual counted quantity**, not a
//  delta (03 §3). Asking for a delta asks them to do arithmetic while standing
//  at a shelf; the service does it instead.
//
//  Neither field is prefilled. A default reason is the reason most careless
//  saves would record, and the ledger's whole job is to be believed later.
//

import SwiftUI

struct AdjustStockSheet: View {
    let productName: String
    let currentQty: Int
    let onConfirm: (Int, String) -> Void

    @State private var countedQty: Int?
    @State private var reason: Reason?
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss

    /// The three reasons of 03 §3. The chosen label becomes the movement's
    /// `note`, which is what makes a ledger row readable a month later.
    enum Reason: String, CaseIterable, Identifiable {
        case expired = "Kedaluwarsa"
        case lost = "Hilang"
        case miscount = "Salah hitung"

        var id: String { rawValue }
    }

    /// What will be recorded, or nil while it is incomplete or a no-op.
    private var result: (qty: Int, reason: Reason)? {
        guard let countedQty, countedQty >= 0, countedQty != currentQty, let reason
        else { return nil }
        return (countedQty, reason)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Jumlah di rak") {
                        TextField("\(max(0, currentQty))", value: $countedQty, format: .number)
                            .keyboardType(.numberPad)
                            .font(.title2.weight(.semibold))
                            .monospacedDigit()
                            .multilineTextAlignment(.trailing)
                            .focused($isFocused)
                    }
                } header: {
                    Text(productName)
                } footer: {
                    Text(summary)
                }

                Section("Alasan") {
                    Picker("Alasan", selection: $reason) {
                        ForEach(Reason.allCases) { reason in
                            Text(reason.rawValue).tag(Optional(reason))
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Koreksi Stok")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Simpan") {
                        if let result { onConfirm(result.qty, result.reason.rawValue) }
                        dismiss()
                    }
                    .disabled(result == nil)
                }
            }
            .onAppear { isFocused = true }
        }
    }

    private var summary: String {
        guard let countedQty else { return "Stok tercatat \(currentQty)" }
        guard countedQty != currentQty else {
            return "Jumlah sama dengan catatan. Tidak ada yang perlu dicatat."
        }
        let delta = countedQty - currentQty
        return "Stok \(currentQty) menjadi \(countedQty) (\(delta > 0 ? "+" : "")\(delta))"
    }
}
