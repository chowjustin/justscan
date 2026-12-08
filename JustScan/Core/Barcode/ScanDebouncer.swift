//
//  ScanDebouncer.swift
//  JustScan
//
//  Decides whether a code the live camera just recognised is a new scan or the
//  same packet still lying in view. The camera loses and re-finds a code many
//  times a second; without this, one packet on the counter sells itself twice.
//
//  Pure logic over an injected instant, so it is testable without a camera.
//

import Foundation

nonisolated struct ScanDebouncer {
    /// How long a code must be out of view before seeing it again counts as a
    /// second scan. Scanning two identical packets means lifting one away.
    static let quietPeriod: Duration = .seconds(1)

    private var lastSeen: [String: ContinuousClock.Instant] = [:]

    /// A code entered the frame. True when it should count as a scan.
    mutating func accepts(_ code: String, at now: ContinuousClock.Instant) -> Bool {
        defer { lastSeen[code] = now }
        guard let last = lastSeen[code] else { return true }
        return last.duration(to: now) >= Self.quietPeriod
    }

    /// A code left the frame (or must be treated as though it just did). The
    /// quiet period runs from here, not from the moment it first appeared —
    /// otherwise a packet held still for five seconds counts again on the
    /// first dropped frame.
    mutating func lost(_ code: String, at now: ContinuousClock.Instant) {
        lastSeen[code] = now
    }
}
