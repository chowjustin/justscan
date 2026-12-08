//
//  ActionStyles.swift
//  JustScan
//
//  The app's two button weights and its bottom action bar. On iOS 26 and later
//  they are Liquid Glass; before that, the bordered system styles. Screens ask
//  for a role and never test the OS version themselves.
//

import SwiftUI

extension View {
    /// The one thing this screen wants the operator to do next.
    @ViewBuilder
    func primaryActionStyle() -> some View {
        if #available(iOS 26.0, *) {
            buttonStyle(.glassProminent).controlSize(.large)
        } else {
            buttonStyle(.borderedProminent).controlSize(.large)
        }
    }

    @ViewBuilder
    func secondaryActionStyle() -> some View {
        if #available(iOS 26.0, *) {
            buttonStyle(.glass).controlSize(.large)
        } else {
            buttonStyle(.bordered).controlSize(.large)
        }
    }

    /// `primaryActionStyle` or `secondaryActionStyle`, chosen by state.
    @ViewBuilder
    func actionStyle(isPrimary: Bool) -> some View {
        if isPrimary { primaryActionStyle() } else { secondaryActionStyle() }
    }

    /// Actions pinned within thumb reach, with the list scrolling underneath.
    @ViewBuilder
    func bottomActionBar(@ViewBuilder content: () -> some View) -> some View {
        let bar = content()
            .padding(.horizontal)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
        if #available(iOS 26.0, *) {
            safeAreaBar(edge: .bottom, spacing: 0) { bar }
        } else {
            safeAreaInset(edge: .bottom, spacing: 0) { bar.background(.bar) }
        }
    }
}
