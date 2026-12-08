//
//  SaleHeadlineTests.swift
//  JustScanTests
//

import Foundation
import Testing
@testable import JustScan

@MainActor
struct SaleHeadlineTests {
    private func sale(_ names: [String], in wiring: TestContainer.SaleWiring) throws -> Sale {
        let lines = try names.map { name in
            let product = try wiring.catalogue.create(name: name, priceRp: 1_000,
                                                      barcode: nil, supplier: nil)
            return DraftLine(productID: product.id, name: name, unitPriceRp: 1_000, qty: 1)
        }
        return try wiring.sales.complete(lines: lines, method: .qris,
                                         cashReceivedRp: nil, customer: nil)
    }

    @Test("05 §10: a row leads with what was sold")
    func test_titleNamesTheGoods() throws {
        let wiring = try TestContainer.sale()
        let one = try sale(["Teh"], in: wiring)
        let three = try sale(["Teh", "Aqua", "Kopi"], in: wiring)

        #expect(SaleHeadline.title(for: one) == "Teh")
        #expect(SaleHeadline.title(for: three) == "Aqua +2 lainnya")
        #expect(SaleHeadline.sequence(of: three) == "002")
    }

    @Test("a sale whose lines are missing falls back to its number")
    func test_titleFallsBackToTheNumber() {
        #expect(SaleHeadline.title(for: Sale(number: "20260821-001")) == "20260821-001")
    }
}
