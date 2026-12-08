//
//  SaleHeadline.swift
//  JustScan
//
//  How a sale is named in a list: its goods, from the snapshots and never a
//  live `Product` (R-05-4). Display only — nothing decides anything from these.
//

import Foundation

enum SaleHeadline {
    /// "Aqua 600ml", or "Aqua 600ml +2 lainnya". Falls back to the number for a
    /// sale whose lines have not synced yet (foundations §6).
    static func title(for sale: Sale) -> String {
        let lines = orderedLines(of: sale)
        guard let first = lines.first else { return sale.number }
        return lines.count == 1
            ? first.nameSnapshot
            : "\(first.nameSnapshot) +\(lines.count - 1) lainnya"
    }

    /// The `NNN` of `{YYYYMMDD}-{NNN}` (R-04-4). The date is already on screen.
    static func sequence(of sale: Sale) -> String {
        sale.number.split(separator: "-").last.map(String.init) ?? sale.number
    }

    /// Sorted explicitly because foundations §6 bans ordered relationships, and
    /// `SaleLine` carries no ordinal and no `createdAt` — left alone the order
    /// is whatever the fetch happened to produce. Name first, then `id` so two
    /// lines that somehow share a name still order the same way twice.
    static func orderedLines(of sale: Sale) -> [SaleLine] {
        (sale.lines ?? []).sorted {
            let byName = $0.nameSnapshot.localizedStandardCompare($1.nameSnapshot)
            if byName != .orderedSame { return byName == .orderedAscending }
            return $0.id.uuidString < $1.id.uuidString
        }
    }
}
