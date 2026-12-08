//
//  CartViewModel.swift
//  JustScan
//
//  The cashier screen's state, and every decision it makes. The view below it
//  renders and taps; it decides nothing (CONVENTIONS.md, layering).
//
//  The cart lives here and only here (R-04-1, D-14). Nothing on this type can
//  reach a `ModelContext`: the draft is a value, and the only writes go through
//  `SaleServicing`.
//

import Foundation

@MainActor
@Observable
final class CartViewModel {
    /// What a scanned code did to the cart.
    enum ScanOutcome: Equatable {
        case added
        case unknown
        case failed
    }

    private(set) var draft = SaleDraft()

    /// The code the last scan could not resolve. Drives the inline banner; the
    /// cart is untouched and the operator can keep scanning (04 §3.5).
    private(set) var unknownBarcode: String?

    private(set) var errorMessage: String?

    /// Whether the live camera is open above the cart (04 §10).
    private(set) var isScannerOpen = false

    /// The line the last add landed on, named on the camera panel so the
    /// operator has confirmation without looking down the list.
    private(set) var lastAddedID: UUID?

    /// Haptic triggers (04 §10). Counters, not state: a second packet of the
    /// same product must buzz too, and removing a line must not.
    private(set) var addCount = 0
    private(set) var unknownCount = 0
    private(set) var saleCount = 0

    /// Set for exactly as long as the success screen is up (04 §3.6).
    private(set) var completedSale: Sale?

    /// Stock as it stood when each product was scanned, for the R-04-6 warning
    /// chip. It is deliberately **not** on `DraftLine`: a line is a price and a
    /// quantity quoted to a customer, and stock is neither.
    private var stockByProductID: [UUID: Int] = [:]

    /// Module 02's shared row, embedded as "Pelanggan" (04 §3.9).
    let customerField: ContactFieldViewModel

    private let catalogue: CatalogueServicing
    private let sales: SaleServicing
    private let scanner: ScannerServicing

    init(catalogue: CatalogueServicing,
         sales: SaleServicing,
         scanner: ScannerServicing,
         contacts: ContactServicing) {
        self.catalogue = catalogue
        self.sales = sales
        self.scanner = scanner
        self.customerField = ContactFieldViewModel(contacts: contacts)
    }

    // MARK: - Reading

    var lines: [DraftLine] { draft.lines }
    var totalRp: Int { draft.totalRp }
    var isEmpty: Bool { draft.isEmpty }

    /// Bayar is disabled on an empty cart. `emptyCart` is still the
    /// service-level guard behind it — the button is a courtesy, not the rule
    /// (04 §3, R-04-7).
    var canTender: Bool { !draft.isEmpty }

    /// R-04-6 and D-05: a warning, never a block. Zero counts, because a shop
    /// that says "0" is already out of stock.
    func isOutOfStock(productID: UUID) -> Bool {
        (stockByProductID[productID] ?? 0) <= 0
    }

    /// R-04-6: what to say on a line the shelf cannot cover, or nil. Never a
    /// block — the goods are already in the customer's hand.
    func stockWarning(for line: DraftLine) -> String? {
        let stock = stockByProductID[line.productID] ?? 0
        if stock <= 0 { return "Stok habis" }
        return line.qty > stock ? "Stok tinggal \(stock)" : nil
    }

    func qty(of productID: UUID) -> Int {
        draft.lines.first { $0.productID == productID }?.qty ?? 0
    }

    var lastAdded: DraftLine? {
        draft.lines.first { $0.productID == lastAddedID }
    }

    var itemCount: Int { draft.lines.reduce(0) { $0 + $1.qty } }

    /// A cash sale with change due stays up until the operator dismisses it:
    /// they are counting notes and the figure must not leave mid-count. With
    /// nothing to hand back the screen clears itself (04 §3.6).
    var successDismissesItself: Bool {
        (completedSale?.changeRp ?? 0) == 0
    }

    // MARK: - Scanning

    /// Opens the live camera, asking for permission at the moment the operator
    /// asked for the thing that needs it.
    func openScanner() async {
        errorMessage = nil
        do {
            try await scanner.prepare()
            isScannerOpen = true
        } catch {
            report(error)
        }
    }

    func closeScanner() {
        isScannerOpen = false
    }

    /// The camera went away after it opened.
    func scannerBecameUnavailable() {
        isScannerOpen = false
        report(POSError.scannerUnavailable)
    }

    /// 04 §3, steps 2–6. One code either grows the cart or explains why it
    /// could not; it never opens a dialog and never loses what is already
    /// there.
    @discardableResult
    func handle(code: String) -> ScanOutcome {
        errorMessage = nil
        do {
            guard let product = try catalogue.findBy(barcode: code) else {
                unknownBarcode = code                       // AC-04-2
                unknownCount += 1
                return .unknown
            }

            unknownBarcode = nil
            add(product)                                    // AC-04-1
            return .added
        } catch {
            report(error)
            return .failed
        }
    }

    /// R-04-2. The price is captured here, when the item enters the cart, and
    /// never re-read: the line was quoted to the customer, so a price edited in
    /// another tab does not change it (04 §8).
    func add(_ product: Product) {
        stockByProductID[product.id] = product.stockQty
        draft.add(productID: product.id, name: product.name,
                  unitPriceRp: product.priceRp)
        lastAddedID = product.id
        addCount += 1
    }

    /// A product created from this screen goes straight into the cart the
    /// operator was filling (04 §8).
    func addCreated(_ product: Product) {
        unknownBarcode = nil
        add(product)
    }

    // MARK: - Editing

    /// R-04-16. Zero removes the line rather than leaving one that sells
    /// nothing.
    func setQty(_ qty: Int, for productID: UUID) {
        draft.setQty(qty, for: productID)
        if draft.lines.contains(where: { $0.productID == productID }) == false {
            stockByProductID[productID] = nil
        }
    }

    func remove(productID: UUID) {
        draft.remove(productID: productID)
        stockByProductID[productID] = nil
    }

    /// Discarding the cart. Nothing was persisted, so nothing is undone
    /// (R-04-1). The customer goes too: the field is hidden while the cart is
    /// empty, so a customer left behind would attach, unseen, to whoever is
    /// next at the counter.
    func discard() {
        reset()
    }

    private func reset() {
        draft.clear()
        stockByProductID = [:]
        unknownBarcode = nil
        lastAddedID = nil
        customerField.detach()
    }

    // MARK: - Tender

    /// 04 §3, step 5. Returns true when the sale committed.
    ///
    /// The cart is emptied **only** on success, and synchronously, so the
    /// screen is ready for the next customer immediately (AC-04-18). A failed
    /// tender leaves the cart exactly as the operator left it, because
    /// re-scanning five items to recover from a save error is not a thing a
    /// shop can do at a counter.
    @discardableResult
    func tender(method: PaymentMethod, cashReceivedRp: Int?) -> Bool {
        errorMessage = nil
        do {
            let sale = try sales.complete(lines: draft.lines,
                                          method: method,
                                          cashReceivedRp: cashReceivedRp,
                                          customer: customerField.ref)
            reset()
            completedSale = sale
            saleCount += 1
            return true
        } catch {
            report(error)
            return false
        }
    }

    // MARK: - Dismissal

    func dismissUnknownBarcode() {
        unknownBarcode = nil
    }

    func dismissError() {
        errorMessage = nil
    }

    func dismissSuccess() {
        completedSale = nil
    }

    private func report(_ error: Error) {
        errorMessage = (error as? POSError)?.message
            ?? POSError.persistenceFailed(String(describing: error)).message
    }
}
