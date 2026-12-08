//
//  ErrorAlert.swift
//  JustScan
//
//  The app's one error alert. When the failure is the camera, it offers
//  "Buka Pengaturan" — an alert that names Settings without opening it is a
//  dead end (01 §8).
//

import SwiftUI
import UIKit

extension View {
    func errorAlert(_ title: String,
                    message: String?,
                    onDismiss: @escaping () -> Void) -> some View {
        modifier(ErrorAlert(title: title, message: message, onDismiss: onDismiss))
    }
}

private struct ErrorAlert: ViewModifier {
    let title: String
    let message: String?
    let onDismiss: () -> Void

    @Environment(\.openURL) private var openURL

    func body(content: Content) -> some View {
        content.alert(
            title,
            isPresented: Binding(get: { message != nil },
                                 set: { if !$0 { onDismiss() } })
        ) {
            if message == POSError.scannerUnavailable.message,
               let settings = URL(string: UIApplication.openSettingsURLString) {
                Button("Buka Pengaturan") { openURL(settings) }
            }
            Button("Tutup", role: .cancel, action: onDismiss)
        } message: {
            Text(message ?? "")
        }
    }
}
