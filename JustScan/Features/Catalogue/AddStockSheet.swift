//
//  AddStockSheet.swift
//  JustScan
//
//  "Tambah Stok" — one number, keyboard already up (03 §3). The field starts
//  empty: prefilled with 1, typing 24 records 124.
//
//  Goods arrived, so this is always a `.restock`; correcting a count is
//  `AdjustStockSheet`, which is a different question with a different answer.
//

import SwiftUI

struct AddStockSheet: View {
    let productName: String
    let currentQty: Int
    let onConfirm: (Int) -> Void

    @State private var qty: Int?
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss

    private var validQty: Int? {
        qty.flatMap { (1...9_999).contains($0) ? $0 : nil }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("0", value: $qty, format: .number)
                        .keyboardType(.numberPad)
                        .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                        .monospacedDigit()
                        .multilineTextAlignment(.center)
                        .focused($isFocused)
                        .accessibilityLabel("Jumlah masuk")
                } header: {
                    Text(productName)
                } footer: {
                    if let validQty {
                        Text("Stok \(currentQty) menjadi \(currentQty + validQty)")
                    } else {
                        Text("Stok sekarang \(currentQty)")
                    }
                }
            }
            .navigationTitle("Tambah Stok")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Never a modal the operator can be trapped in (CONVENTIONS.md).
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Simpan") {
                        if let validQty { onConfirm(validQty) }
                        dismiss()
                    }
                    .disabled(validQty == nil)
                }
            }
            .onAppear { isFocused = true }
        }
        .presentationDetents([.medium, .large])
    }
}
