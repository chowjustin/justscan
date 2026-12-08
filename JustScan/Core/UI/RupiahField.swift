//
//  RupiahField.swift
//  JustScan
//
//  The one rupiah input. Formats live (`Rp 12.000`) over an `Int?`; the digits
//  the operator types are the rupiah, exactly. Used by the product form and the
//  tender sheet, so an amount looks the same wherever it is typed.
//

import SwiftUI
import UIKit

struct RupiahField: View {
    let prompt: String
    @Binding var amountRp: Int?

    @State private var text = ""
    @FocusState private var isFocused: Bool

    /// Twelve digits is far past any till and far short of overflow.
    private static let maxDigits = 12

    var body: some View {
        TextField(prompt, text: $text)
        .onAppear { text = formatted }
        // Typed: digits become the amount, and the field shows it formatted. A
        // computed binding will not do — SwiftUI ignores its getter mid-edit.
        .onChange(of: text) {
            let digits = text.filter { ("0"..."9").contains($0) }
            amountRp = Int(digits.prefix(Self.maxDigits))
            if text != formatted { text = formatted }
        }
        // Set from outside, by a quick-pick tile.
        .onChange(of: amountRp) {
            if text != formatted { text = formatted }
        }
        .keyboardType(.numberPad)
        .monospacedDigit()
        .focused($isFocused)
        // Focusing selects the amount, so typing replaces it. Otherwise a tap
        // that lands left of "Rp 99.000" turns a typed 5 into 599.000.
        .onReceive(NotificationCenter.default.publisher(
            for: UITextField.textDidBeginEditingNotification)
        ) { note in
            guard let field = note.object as? UITextField else { return }
            Task { @MainActor in
                guard isFocused else { return }
                field.selectedTextRange = field.textRange(from: field.beginningOfDocument,
                                                          to: field.endOfDocument)
            }
        }
    }

    private var formatted: String {
        amountRp.map { Rp.format($0) } ?? ""
    }
}
