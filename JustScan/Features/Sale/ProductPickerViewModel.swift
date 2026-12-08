//
//  ProductPickerViewModel.swift
//  JustScan
//
//  The catalogue as the cashier sees it: find by name, tap to sell (04 §3).
//  Reads only — adding to the cart belongs to `CartViewModel`.
//

import Foundation

@MainActor
@Observable
final class ProductPickerViewModel {
    private(set) var products: [Product] = []
    private(set) var errorMessage: String?

    /// Bound to `.searchable`. The view calls `load()` when it changes.
    var query: String = ""

    private let catalogue: CatalogueServicing

    init(catalogue: CatalogueServicing) {
        self.catalogue = catalogue
    }

    func load() {
        do {
            products = try catalogue.search(query)
        } catch {
            products = []
            errorMessage = (error as? POSError)?.message
                ?? POSError.persistenceFailed(String(describing: error)).message
        }
    }

    func dismissError() {
        errorMessage = nil
    }
}
