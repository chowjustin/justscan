//
//  VoidSheet.swift
//  JustScan
//
//  Sale summary, a required reason, and a destructive confirm (04 §10). The
//  common reasons are one tap; "Lainnya" opens a text field.
//
//  The way out reads "Kembali", never "Batal": beside "Batalkan Transaksi" the
//  two differ by three letters and mean opposite things.
//
//  Presented from module 05's sale detail screen; the void itself belongs to
//  this module. There is no approval step, because there is nobody to approve
//  it (04 §2, foundations §3).
//

import SwiftUI

struct VoidSheet: View {
    let sale: Sale
    /// Committed by the caller — a sheet does not call a service.
    let onConfirm: (String) -> Void

    /// R-04-14.
    private static let reasonLimit = 120

    private enum Preset: String, CaseIterable, Identifiable {
        case wrongItem = "Salah barang"
        case wrongQty = "Salah jumlah"
        case changedMind = "Pelanggan batal beli"
        case other = "Lainnya"

        var id: String { rawValue }
    }

    @State private var preset: Preset?
    @State private var customReason = ""
    @FocusState private var isCustomFocused: Bool
    @Environment(\.dismiss) private var dismiss

    private var reason: String {
        guard let preset else { return "" }
        return preset == .other
            ? customReason.trimmingCharacters(in: .whitespacesAndNewlines)
            : preset.rawValue
    }

    private var isValid: Bool {
        (1...Self.reasonLimit).contains(reason.count)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Total") {
                        Text(Rp.format(sale.totalRp)).monospacedDigit()
                    }
                    LabeledContent("Waktu", value: JakartaDay.shortDateTime(sale.createdAt))
                    LabeledContent("Nomor", value: sale.number)
                }

                Section {
                    Picker("Alasan", selection: $preset) {
                        ForEach(Preset.allCases) { preset in
                            Text(preset.rawValue).tag(Optional(preset))
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()

                    if preset == .other {
                        TextField("Tulis alasan", text: $customReason, axis: .vertical)
                            .lineLimit(1...4)
                            .focused($isCustomFocused)
                    }
                } header: {
                    Text("Alasan")
                } footer: {
                    if preset == .other {
                        Text("\(reason.count)/\(Self.reasonLimit)")
                    }
                }
            }
            .onChange(of: preset) { isCustomFocused = preset == .other }
            .bottomActionBar {
                VStack(spacing: 10) {
                    Text("Stok dikembalikan dan transaksi tidak dihitung lagi.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Button(role: .destructive) {
                        onConfirm(reason)
                        dismiss()
                    } label: {
                        Text("Batalkan Transaksi")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .primaryActionStyle()
                    .tint(.red)
                    .disabled(!isValid)
                }
            }
            .navigationTitle("Batalkan Transaksi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kembali", role: .cancel) { dismiss() }
                }
            }
        }
    }
}

#if DEBUG
#Preview {
    VoidSheet(
        sale: Sale(number: "20260821-001", totalRp: 29_000, method: .cash,
                   cashReceivedRp: 50_000, changeRp: 21_000),
        onConfirm: { _ in }
    )
}
#endif
